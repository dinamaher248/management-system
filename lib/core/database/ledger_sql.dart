/// The treasury ledger: every money operation in the system, from every page.
///
/// Columns: kind, doc_id, date, ref, party, total, cash, account_id, created_at.
/// `cash` is the effect on the cash account (in > 0, out < 0, credit = 0).
/// `account_id` is the cash account (الخزنة، شخص، محفظة) the money went
/// through. The treasury total is the sum over every account.
///
/// Sources:
///   purchase          purchase_documents (cash = paid with the purchase)
///   supplier_payment  supplier_payments
///   sale              invoices (cash = the treasury row written at sale time,
///                     so later collections are not counted twice)
///   sale_return       sale_returns (cash = negative refund row in
///                     treasury_transactions when refund_cash = 1)
///   collection        payments of type 'collect'
///   expense           expenses
///   transfer_out/in   cash_transfers (two rows; their sum is zero)
///   treasury's own    deposits, withdrawals and old custody rows
const String ledgerSql = '''
SELECT 'purchase' AS kind, pd.id AS doc_id, pd.purchase_date AS date,
       pd.document_number AS ref, COALESCE(s.name, '') AS party,
       pd.total_amount AS total, -pd.paid_amount AS cash,
       COALESCE(pd.cash_account_id, 1) AS account_id, pd.created_at AS created_at
FROM purchase_documents pd
LEFT JOIN suppliers s ON s.id = pd.supplier_id
WHERE COALESCE(pd.cancelled_at, '') = ''
UNION ALL
SELECT 'supplier_payment', sp.id, sp.payment_date, sp.payment_ref,
       COALESCE(s.name, ''), sp.amount, -sp.amount,
       COALESCE(sp.cash_account_id, 1), sp.created_at
FROM supplier_payments sp
LEFT JOIN suppliers s ON s.id = sp.supplier_id
WHERE COALESCE(sp.cancelled_at, '') = ''
UNION ALL
SELECT 'sale', i.id, substr(i.date, 1, 10), i.invoice_number,
       COALESCE(i.customer_name, ''), i.amount,
       COALESCE((SELECT SUM(t.amount) FROM treasury_transactions t
                 WHERE t.related_type = 'invoice' AND t.related_id = i.id), 0),
       COALESCE(i.cash_account_id, 1), i.created_at
FROM invoices i
WHERE COALESCE(i.status, '') != 'cancelled'
  AND COALESCE(i.cancelled_at, '') = ''
UNION ALL
SELECT 'sale_return', sr.id, substr(sr.return_date, 1, 10), sr.return_number,
       COALESCE(sr.customer_name, ''), sr.total_amount,
       COALESCE((SELECT SUM(t.amount) FROM treasury_transactions t
                 WHERE t.related_type = 'sale_return' AND t.related_id = sr.id), 0),
       COALESCE(sr.cash_account_id, 1), sr.created_at
FROM sale_returns sr
WHERE COALESCE(sr.cancelled_at, '') = ''
UNION ALL
SELECT 'collection', p.id, substr(COALESCE(p.date, p.created_at), 1, 10),
       p.payment_number, COALESCE(c.name, ''), p.amount, p.amount,
       COALESCE(p.cash_account_id, 1), p.created_at
FROM payments p
LEFT JOIN customers c ON c.id = p.customer_id
WHERE COALESCE(p.type, 'collect') = 'collect'
  AND COALESCE(p.cancelled_at, '') = ''
UNION ALL
SELECT 'expense', e.id, substr(e.date, 1, 10), COALESCE(e.category, ''),
       e.description, e.amount, -e.amount,
       COALESCE(e.cash_account_id, 1), e.created_at
FROM expenses e
WHERE COALESCE(e.cancelled_at, '') = ''
UNION ALL
SELECT 'transfer_out', ct.id, ct.date, COALESCE(ct.notes, ''),
       COALESCE(a.name, ''), ct.amount, -ct.amount, ct.from_account_id, ct.created_at
FROM cash_transfers ct
LEFT JOIN cash_accounts a ON a.id = ct.to_account_id
WHERE COALESCE(ct.cancelled_at, '') = ''
UNION ALL
SELECT 'transfer_in', ct.id, ct.date, COALESCE(ct.notes, ''),
       COALESCE(a.name, ''), ct.amount, ct.amount, ct.to_account_id, ct.created_at
FROM cash_transfers ct
LEFT JOIN cash_accounts a ON a.id = ct.from_account_id
WHERE COALESCE(ct.cancelled_at, '') = ''
UNION ALL
SELECT t.transaction_type, t.id, t.date, t.transaction_ref,
       COALESCE(t.notes, ''), ABS(t.amount), t.amount,
       COALESCE(t.cash_account_id, 1), t.created_at
FROM treasury_transactions t
WHERE t.transaction_type IN
      ('capital_deposit', 'withdrawal', 'driver_advance', 'driver_settlement')
  AND COALESCE(t.cancelled_at, '') = ''
''';

/// Cash in the treasury = sum of every ledger line's cash effect over every
/// account (the box, each custody holder and the wallet).
const String cashBalanceSql =
    'SELECT COALESCE(SUM(cash), 0) AS balance FROM ($ledgerSql)';
