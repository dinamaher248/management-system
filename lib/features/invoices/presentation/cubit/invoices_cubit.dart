import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoices_repository.dart';
import 'invoices_state.dart';

class InvoicesCubit extends Cubit<InvoicesState> {
  final InvoicesRepository _repo;

  InvoicesCubit(this._repo) : super(InvoicesInitial());

  // قائمة الفواتير الأصلية للرجوع إليها عند التصفية
  List<Invoice> _allInvoices = [];

  Future<void> load({int limit = 200}) async {
    emit(InvoicesLoading());
    try {
      final list = await _repo.getInvoices(limit: limit);
      _allInvoices = list;
      emit(InvoicesLoaded(list));
    } catch (e) {
      emit(InvoicesError(e.toString()));
    }
  }

  Future<void> createInvoice(Map<String, dynamic> invoiceData) async {
    emit(InvoicesLoading());
    try {
      await _repo.createInvoice(invoiceData);
      await load();
    } catch (e) {
      emit(InvoicesError(e.toString()));
    }
  }

  Future<void> updateInvoice(int id, Map<String, dynamic> data) async {
    emit(InvoicesLoading());
    try {
      await _repo.updateInvoice(id, data);
      await load();
    } catch (e) {
      emit(InvoicesError(e.toString()));
    }
  }

  Future<void> deleteInvoice(int id) async {
    emit(InvoicesLoading());
    try {
      await _repo.deleteInvoice(id);
      await load();
    } catch (e) {
      emit(InvoicesError(e.toString()));
    }
  }

  /// تصفية الفواتير بمعايير متعددة
  void filterInvoices({
    String? search,
    int? customerId,
    DateTime? fromDate,
    DateTime? toDate,
    String? status,
  }) {
    // إذا لم تُحمَّل الفواتير بعد فلا نفعل شيئاً
    if (_allInvoices.isEmpty && state is! InvoicesLoaded) return;

    // ابدأ من القائمة الأصلية الكاملة
    List<Invoice> filtered = List.from(_allInvoices);

    // تصفية بالنص (رقم الفاتورة أو اسم العميل)
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      filtered = filtered.where((inv) {
        return inv.invoiceNumber.toLowerCase().contains(q) ||
            inv.customerName.toLowerCase().contains(q);
      }).toList();
    }

    // تصفية بالعميل المحدد
    if (customerId != null) {
      filtered = filtered.where((inv) => inv.customerId == customerId).toList();
    }

    // تصفية بالتاريخ من
    if (fromDate != null) {
      filtered = filtered.where((inv) {
        try {
          final d = DateTime.parse(inv.date);
          return !d.isBefore(fromDate);
        } catch (_) {
          return true;
        }
      }).toList();
    }

    // تصفية بالتاريخ إلى
    if (toDate != null) {
      filtered = filtered.where((inv) {
        try {
          final d = DateTime.parse(inv.date);
          return !d.isAfter(toDate.add(const Duration(days: 1)));
        } catch (_) {
          return true;
        }
      }).toList();
    }

    // تصفية بالحالة
    if (status != null && status != 'all') {
      filtered = filtered.where((inv) => inv.status == status).toList();
    }

    emit(
      InvoicesLoaded(
        _allInvoices,
        filteredInvoices: filtered,
        searchQuery: search,
        customerId: customerId,
        fromDate: fromDate,
        toDate: toDate,
        statusFilter: status,
      ),
    );
  }

  Future<void> exportToPDF(Invoice invoice) async {
    try {
      final pdfData = await _repo.generateInvoicePDF(invoice);
      await Printing.layoutPdf(onLayout: (_) async => pdfData);
    } catch (e) {
      emit(InvoicesError('فشل في تصدير PDF: ${e.toString()}'));
    }
  }

  /// حساب مؤشرات الأداء الرئيسية KPI
  Map<String, dynamic> getKPIData() {
    if (state is! InvoicesLoaded) {
      return {
        'totalInvoices': 0,
        'todayInvoices': 0,
        'totalSales': 0.0,
        'totalDue': 0.0,
      };
    }

    final invoices = _allInvoices;
    final today = DateTime.now().toIso8601String().substring(0, 10);

    double totalSales = 0.0;
    double totalDue = 0.0;
    int todayCount = 0;

    for (var invoice in invoices) {
      // إجمالي المبيعات = مجموع قيم الفواتير
      totalSales += invoice.amount;
      // إجمالي المستحق = مجموع المبالغ المتبقية غير المدفوعة
      totalDue += invoice.remainingAmount;
      if (invoice.date.startsWith(today)) todayCount++;
    }

    return {
      'totalInvoices': invoices.length,
      'todayInvoices': todayCount,
      'totalSales': totalSales,
      'totalDue': totalDue,
    };
  }
}
