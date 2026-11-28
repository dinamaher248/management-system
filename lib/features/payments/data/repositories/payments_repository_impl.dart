import '../../../../core/database/database_service.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/services/audit_service.dart';
import '../../domain/repositories/payments_repository.dart';
import '../datasources/payments_local_datasource.dart';

class PaymentsRepositoryImpl implements PaymentsRepository {
  final PaymentsLocalDataSource datasource;
  PaymentsRepositoryImpl(this.datasource);

  @override
  Future<int> createPayment(Map<String, Object?> values) async {
    final audit = di.sl<AuditService>();
    final dbService = di.sl<DatabaseService>();

    int id = 0;
    await dbService.runInTransaction((txn) async {
      // ── 1. حفظ العملية في جدول payments ─────────────
      id = await txn.insert('payments', values);

      final customerId = values['customer_id'];
      final amount = values['amount'];
      if (customerId == null || amount == null) return;

      final double paymentAmount = amount is int
          ? amount.toDouble()
          : amount as double;
      final type = values['type'] as String?;

      // ── 2. جلب بيانات العميل ─────────────────────────
      final customerRows = await txn.query(
        'customers',
        where: 'id = ?',
        whereArgs: [customerId],
      );
      if (customerRows.isEmpty) return;

      final customer = customerRows.first;

      if (type == 'collect' || type == null) {
        // ── تحصيل مبلغ: يُضاف لـ paid_amount (يقلل الديون) ──
        final currentPaid =
            (customer['paid_amount'] as num?)?.toDouble() ?? 0.0;
        final tomatoAmount =
            (customer['tomato_amount'] as num?)?.toDouble() ?? 0.0;

        // المبلغ المحصّل يُضاف إلى إجمالي المدفوعات
        final newPaidAmount = currentPaid + paymentAmount;

        // المبلغ المتبقي من ديون الطماطم بعد التحصيل
        final remainingDebt = tomatoAmount - newPaidAmount;
        await txn.update(
          'customers',
          {'paid_amount': newPaidAmount},
          where: 'id = ?',
          whereArgs: [customerId],
        );

        // تحديث remaining_debt في سجل الدفعة
        await txn.update(
          'payments',
          {'remaining_debt': remainingDebt < 0 ? 0 : remainingDebt},
          where: 'id = ?',
          whereArgs: [id],
        );

        // تحديث الفواتير المرتبطة بالعميل لتعكس الدفعة
        await _updateInvoicesAfterPayment(txn, customerId, paymentAmount);
      } else if (type == 'receiveEmptyCrates') {
        // ── استلام أقفاص فارغة: تُضاف للأقفاص المرتجعة ──
        final currentReturned = customer['crates_returned'] as int? ?? 0;
        final newReturned = currentReturned + paymentAmount.toInt();

        await txn.update(
          'customers',
          {'crates_returned': newReturned},
          where: 'id = ?',
          whereArgs: [customerId],
        );

        // تحديث المخزون: الأقفاص تعود للمخزن
        final invRes = await txn.rawQuery('SELECT * FROM inventory LIMIT 1');
        if (invRes.isNotEmpty) {
          final inv = invRes.first;
          var warehouse = inv['warehouse_crates'] as int? ?? 0;
          var customerCrates = inv['customer_crates'] as int? ?? 0;

          // الأقفاص المستلمة تعود للمخزن
          warehouse += paymentAmount.toInt();
          // وتُحذف من رصيد العميل
          customerCrates -= paymentAmount.toInt();

          await txn.update(
            'inventory',
            {
              'warehouse_crates': warehouse,
              // رصيد العميل لا يقل عن صفر
              'customer_crates': customerCrates < 0 ? 0 : customerCrates,
              'updated_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [inv['id']],
          );
        }
      } else if (type == 'receiveDepositFromCustomer') {
        final currentDepositReceived =
            (customer['deposit_received'] as num?)?.toDouble() ?? 0.0;

        final newDepositReceived = currentDepositReceived + paymentAmount;

        await txn.update(
          'customers',
          {'deposit_received': newDepositReceived},
          where: 'id = ?',
          whereArgs: [customerId],
        );
      } else if (type == 'payDeposit') {
        // ── صرف رهن الأقفاص: يُضاف لـ deposit_paid ─────
        // (لا يُغير paid_amount لأنه ليس تحصيل ديون طماطم)
        final currentDepositPaid =
            (customer['deposit_paid'] as num?)?.toDouble() ?? 0.0;

        // إجمالي رهن الأقفاص المصروف للعميل
        final newDepositPaid = currentDepositPaid + paymentAmount;

        await txn.update(
          'customers',
          {'deposit_paid': newDepositPaid},
          where: 'id = ?',
          whereArgs: [customerId],
        );
      }
    });

    await audit.log(action: 'create_payment', newValue: values.toString());
    return id;
  }

  /// تحديث حالة الفواتير بعد استلام دفعة من العميل
  Future<void> _updateInvoicesAfterPayment(
    dynamic txn,
    dynamic customerId,
    double paymentAmount,
  ) async {
    // جلب الفواتير غير المدفوعة للعميل مرتبة من الأقدم للأحدث
    final invoices = await txn.query(
      'invoices',
      where: "customer_id = ? AND status != 'paid'",
      whereArgs: [customerId],
      orderBy: 'created_at ASC',
    );

    double remaining = paymentAmount;

    for (final invoice in invoices) {
      if (remaining <= 0) break;

      final invoiceId = invoice['id'] as int;
      final invoiceRemaining =
          (invoice['remaining_amount'] as num?)?.toDouble() ?? 0.0;
      final invoicePaid = (invoice['paid_amount'] as num?)?.toDouble() ?? 0.0;

      if (invoiceRemaining <= 0) continue;

      if (remaining >= invoiceRemaining) {
        // الدفعة تغطي هذه الفاتورة بالكامل
        remaining -= invoiceRemaining;
        await txn.update(
          'invoices',
          {
            'paid_amount': invoicePaid + invoiceRemaining,
            'remaining_amount': 0.0,
            'status': 'paid',
          },
          where: 'id = ?',
          whereArgs: [invoiceId],
        );
      } else {
        // الدفعة تغطي جزءاً من هذه الفاتورة
        await txn.update(
          'invoices',
          {
            'paid_amount': invoicePaid + remaining,
            'remaining_amount': invoiceRemaining - remaining,
            'status': 'partial',
          },
          where: 'id = ?',
          whereArgs: [invoiceId],
        );
        remaining = 0;
      }
    }
  }

  @override
  Future<List<Map<String, Object?>>> getPayments({int? limit, int? offset}) =>
      datasource.fetchPayments(limit, offset);

  @override
  Future<int> updatePayment(int id, Map<String, Object?> values) async {
    final res = await datasource.updatePayment(id, values);
    final audit = di.sl<AuditService>();
    await audit.log(action: 'update_payment', newValue: values.toString());
    return res;
  }

  @override
  Future<int> deletePayment(int id) async {
    final res = await datasource.deletePayment(id);
    final audit = di.sl<AuditService>();
    await audit.log(action: 'delete_payment', newValue: 'id:$id');
    return res;
  }

  @override
  Future<double> totalPayments() => datasource.sumPayments();
}
