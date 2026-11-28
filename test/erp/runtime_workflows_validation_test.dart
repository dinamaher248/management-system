import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:crates_management_system/core/database/database_service.dart';
import 'package:crates_management_system/core/services/inventory_service.dart';
import 'package:crates_management_system/core/services/reporting_service.dart';
import 'package:crates_management_system/core/services/treasury_service.dart';
import 'package:crates_management_system/core/services/wac_service.dart';
import 'package:crates_management_system/features/purchases/data/datasources/purchases_local_datasource.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ERP V18 — Complete End-to-End Runtime Workflows Validation', () {
    late DatabaseService db;
    late WacService wac;
    late InventoryService inventory;
    late TreasuryService treasury;
    late ReportingService reporting;
    late PurchasesLocalDataSource purchasesDs;

    setUp(() async {
      db = DatabaseService();
      await db.initForTesting();
      wac = WacService(db);
      inventory = InventoryService(db, wac);
      treasury = TreasuryService(db);
      reporting = ReportingService(db);
      purchasesDs = PurchasesLocalDataSource(db, wac, inventory);
    });

    tearDown(() async {
      await db.closeDatabase();
    });

    test('11 Workflows: Products, Suppliers, Purchases, WAC, Transfers, Sales, Debt, Treasury, Expenses, Reconciliations, Returns & Reports', () async {
      // ─────────────────────────────────────────────────────────────
      // Workflow 1: Create a product and supplier
      // ─────────────────────────────────────────────────────────────
      final productId = await db.insert('products', {
        'name': 'Mozzarella Cheese',
        'unit': 'kg',
        'description': 'dairy',
        'is_active': 1,
        'created_at': '2026-01-01T00:00:00Z',
      });
      expect(productId, isPositive);

      final supplierId = await db.insert('suppliers', {
        'name': 'Al-Marai Dairy Supplier',
        'phone': '01011112222',
        'address': 'Alexandria, Egypt',
        'opening_balance': 0.0,
        'is_active': 1,
        'created_at': '2026-01-01T00:00:00Z',
      });
      expect(supplierId, isPositive);

      // Verify supplier was saved correctly
      final supplierRow = await db.query('SELECT * FROM suppliers WHERE id = ?', [supplierId]);
      expect(supplierRow.first['name'], 'Al-Marai Dairy Supplier');

      // ─────────────────────────────────────────────────────────────
      // Workflow 2: Record a purchase and verify weighted average cost
      // ─────────────────────────────────────────────────────────────
      // Central warehouse (hub_id=1) receives:
      // Purchase 1: 50 kg @ 100 EGP
      await purchasesDs.createAndPost(
        header: {
          'document_number': 'PO-MOZ-1',
          'hub_id': 1,
          'supplier_id': supplierId,
          'purchase_date': '2026-01-02',
          'transport_cost': 0.0,
        },
        lines: [
          {'product_id': productId, 'quantity': 50.0, 'unit_cost': 100.0},
        ],
      );

      var wacData = await wac.getProductWac(productId);
      expect(wacData.totalQuantity, 50.0);
      expect(wacData.currentWac, 100.0);
      expect(wacData.totalValue, 5000.0);

      // Purchase 2: 50 kg @ 120 EGP
      await purchasesDs.createAndPost(
        header: {
          'document_number': 'PO-MOZ-2',
          'hub_id': 1,
          'supplier_id': supplierId,
          'purchase_date': '2026-01-03',
          'transport_cost': 0.0,
        },
        lines: [
          {'product_id': productId, 'quantity': 50.0, 'unit_cost': 120.0},
        ],
      );

      // Total quantity = 100 kg, Total value = 50*100 + 50*120 = 5000 + 6000 = 11000
      // WAC = 11000 / 100 = 110.0 EGP/kg
      wacData = await wac.getProductWac(productId);
      expect(wacData.totalQuantity, 100.0);
      expect(wacData.currentWac, 110.0);
      expect(wacData.totalValue, 11000.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 3: Transfer stock from central warehouse to vehicle (Aggregate Transfer)
      // ─────────────────────────────────────────────────────────────
      // Vehicle 1 (hubId=2)
      await db.insert('hubs', {
        'id': 2,
        'name': 'سيارة توزيع رقم 1',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': '2026-01-01T00:00:00Z',
      });

      // Transfer 40 kg from Hub 1 (Central) to Hub 2 (Vehicle 1) without selecting purchase batches
      final transfer1 = await inventory.postTransfer(
        sourceHubId: 1,
        destHubId: 2,
        productId: productId,
        quantity: 40.0,
        transferDate: '2026-01-04',
        createdBy: 1,
      );
      expect(transfer1.valueMoved, 4400.0);

      // Verify stock balances
      expect(await db.getHubStock(1, productId), 60.0);
      expect(await db.getHubStock(2, productId), 40.0);

      // WAC remains unchanged company-wide
      wacData = await wac.getProductWac(productId);
      expect(wacData.currentWac, 110.0);
      expect(wacData.totalQuantity, 100.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 4: Transfer stock between vehicles
      // ─────────────────────────────────────────────────────────────
      // Vehicle 2 (hubId=3)
      await db.insert('hubs', {
        'id': 3,
        'name': 'سيارة توزيع رقم 2',
        'hub_type': 'vehicle',
        'is_active': 1,
        'created_at': '2026-01-01T00:00:00Z',
      });

      // Transfer 15 kg from Vehicle 1 (Hub 2) to Vehicle 2 (Hub 3)
      final transfer2 = await inventory.postTransfer(
        sourceHubId: 2,
        destHubId: 3,
        productId: productId,
        quantity: 15.0,
        transferDate: '2026-01-05',
        createdBy: 1,
      );
      expect(transfer2.valueMoved, 1650.0);

      expect(await db.getHubStock(2, productId), 25.0);
      expect(await db.getHubStock(3, productId), 15.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 5 & 6: Customer sales invoice, customer debt & treasury cash movements
      // ─────────────────────────────────────────────────────────────
      final customerId = await db.insert('customers', {
        'name': 'سوبر ماركت السلام',
        'phone': '01200000000',
        'address': 'Cairo',
        'tomato_amount': 0.0,
        'paid_amount': 0.0,
        'crates_taken': 0,
        'crates_returned': 0,
        'created_at': '2026-01-01T00:00:00Z',
      });

      // Customer buys 10 kg @ 160 EGP = 1600 EGP from Vehicle 2 (Hub 3)
      // Pays 600 EGP cash down payment, remaining 1000 EGP on debt
      final invoiceId = await db.insert('invoices', {
        'invoice_number': 'INV-20260106-001',
        'customer_id': customerId,
        'customer_name': 'سوبر ماركت السلام',
        'date': '2026-01-06',
        'transaction_type': 'بيع',
        'product_id': productId,
        'hub_id': 3,
        'quantity': 10,
        'unit_price': 160.0,
        'amount': 1600.0,
        'discount': 0.0,
        'paid_amount': 600.0,
        'remaining_amount': 1000.0,
        'status': 'partial',
        'crates_delivered': 5,
        'crates_returned': 0,
        'previous_balance': 0,
        'current_balance': 5,
        'created_at': '2026-01-06T12:00:00Z',
      });

      // Post sale in inventory service: deducts 10 kg from Vehicle 2 and snapshots WAC (110.0)
      final saleSnapshot = await inventory.postSale(
        invoiceId: invoiceId,
        hubId: 3,
        productId: productId,
        quantity: 10.0,
        salePrice: 160.0,
        saleDate: '2026-01-06',
        postedBy: 1,
      );
      expect(saleSnapshot.wacAtSale, 110.0);
      expect(saleSnapshot.totalCost, 1100.0);
      expect(saleSnapshot.totalProfit, 500.0);

      // Vehicle 2 stock should be 15 - 10 = 5 kg
      expect(await db.getHubStock(3, productId), 5.0);

      // Update customer debt & crates
      await db.query('''
        UPDATE customers
        SET tomato_amount = tomato_amount + 1600.0,
            paid_amount = paid_amount + 600.0,
            crates_taken = crates_taken + 5
        WHERE id = ?
      ''', [customerId]);

      final custRow = (await db.query('SELECT * FROM customers WHERE id = ?', [customerId])).first;
      final remainingDebt = (custRow['tomato_amount'] as num).toDouble() - (custRow['paid_amount'] as num).toDouble();
      expect(remainingDebt, 1000.0);
      expect(custRow['crates_taken'], 5);

      // Record cash collection into Treasury
      await treasury.recordTransaction(
        type: 'collection',
        amount: 600.0,
        date: '2026-01-06',
        relatedId: invoiceId,
        relatedType: 'invoice',
        notes: 'دفعة مقدمة فاتورة INV-20260106-001',
      );

      final treasuryBalAfterSale = await treasury.getBalance();
      expect(treasuryBalAfterSale, 600.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 7: Record supplier payment
      // ─────────────────────────────────────────────────────────────
      // Pay 2500 EGP to supplier Al-Marai from Treasury
      final suppPaymentId = await db.insert('supplier_payments', {
        'payment_ref': 'PAY-001',
        'supplier_id': supplierId,
        'amount': 2500.0,
        'payment_date': '2026-01-07',
        'method': 'cash',
        'notes': 'سداد دفعة للمورد',
        'created_at': '2026-01-07T10:00:00Z',
      });
      expect(suppPaymentId, isPositive);

      await treasury.recordTransaction(
        type: 'supplier_payment',
        amount: -2500.0,
        date: '2026-01-07',
        relatedId: suppPaymentId,
        relatedType: 'supplier_payment',
        notes: 'سداد نقدي للمورد المراعي',
      );

      // Net treasury: 600 - 2500 = -1900 EGP
      expect(await treasury.getBalance(), -1900.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 8: Record vehicle expenses
      // ─────────────────────────────────────────────────────────────
      final expenseId = await db.insert('expenses', {
        'amount': 300.0,
        'description': 'وقود وتغيير زيت سيارة 1',
        'category': 'وقود وصيانة',
        'date': '2026-01-08',
        'created_at': '2026-01-08T09:00:00Z',
      });
      expect(expenseId, isPositive);

      await treasury.recordTransaction(
        type: 'expense',
        amount: -300.0,
        date: '2026-01-08',
        relatedId: expenseId,
        relatedType: 'expense',
        notes: 'مصروف وقود سيارة 1',
      );

      // Net treasury: -1900 - 300 = -2200 EGP
      expect(await treasury.getBalance(), -2200.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 9: Perform stock reconciliation
      // ─────────────────────────────────────────────────────────────
      // Physical count at Hub 2 (Vehicle 1) finds 24 kg instead of system 25 kg (1 kg damaged/shortage)
      final recResult = await inventory.postStockReconciliation(
        hubId: 2,
        productId: productId,
        physicalQuantity: 24.0,
        reason: 'damaged',
        reconciliationDate: '2026-01-09',
        createdBy: 1,
        notes: 'تلف 1 كجم أثناء النقل',
      );
      expect(recResult.differenceQuantity, -1.0);
      expect(recResult.valueImpact, closeTo(110.0, 0.01));
      expect(await db.getHubStock(2, productId), 24.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 10: Record a sales return
      // ─────────────────────────────────────────────────────────────
      // Customer returns 2 kg @ 160 EGP
      final returnId = await inventory.postSaleReturn(
        hubId: 3,
        productId: productId,
        quantity: 2.0,
        returnPrice: 160.0,
        returnDate: '2026-01-10',
        customerId: customerId,
        invoiceId: invoiceId,
        createdBy: 1,
        notes: 'إرجاع عبوتين غير مطابقتين للطلب',
      );
      expect(returnId, isPositive);

      // Hub 3 stock restored: 5 + 2 = 7 kg
      expect(await db.getHubStock(3, productId), 7.0);

      // ─────────────────────────────────────────────────────────────
      // Workflow 11: View financial and inventory reports
      // ─────────────────────────────────────────────────────────────
      // Financial Statement (P&L)
      final finStatement = await reporting.getFinancialStatement(
        fromDate: '2026-01-01',
        toDate: '2026-01-31',
      );
      expect(finStatement.totalRevenue, 1600.0);
      expect(finStatement.totalCogs, 1100.0);
      expect(finStatement.grossProfit, 500.0);
      expect(finStatement.totalOperatingExpenses, 300.0);
      expect(finStatement.netProfit, 200.0);

      // Stock Valuation Report
      final valuation = await reporting.getStockValuationReport();
      expect(valuation.isNotEmpty, isTrue);

      // Central Warehouse (Hub 1): 60 kg @ 110 = 6600 EGP
      // Vehicle 1 (Hub 2): 24 kg @ 110 = 2640 EGP
      // Vehicle 2 (Hub 3): 7 kg @ 110 = 770 EGP
      final hub1Val = valuation.firstWhere((v) => v.hubId == 1 && v.productId == productId);
      expect(hub1Val.quantity, 60.0);
      expect(hub1Val.carryingValue, closeTo(6600.0, 0.01));

      final hub2Val = valuation.firstWhere((v) => v.hubId == 2 && v.productId == productId);
      expect(hub2Val.quantity, 24.0);
      expect(hub2Val.carryingValue, closeTo(2640.0, 0.01));

      final hub3Val = valuation.firstWhere((v) => v.hubId == 3 && v.productId == productId);
      expect(hub3Val.quantity, 7.0);
      expect(hub3Val.carryingValue, closeTo(770.0, 0.01));
    });
  });
}
