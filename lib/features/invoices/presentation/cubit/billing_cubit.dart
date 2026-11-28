import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../domain/entities/bill_invoice.dart';
import '../../domain/repositories/bill_invoices_repository.dart';
import 'billing_state.dart';

class BillInvoicesCubit extends Cubit<BillInvoicesState> {
  final BillInvoicesRepository _repo;

  BillInvoicesCubit(this._repo) : super(BillInvoicesInitial());

  List<BillInvoice> _all = [];

  Future<void> load() async {
    emit(BillInvoicesLoading());
    try {
      await _repo.ensureTable();
      _all = await _repo.getAllBillInvoices();
      final incoming = await _repo.getTotalIncoming();
      final outgoing = await _repo.getTotalOutgoing();
      final today = await _repo.getTodayCount();
      emit(
        BillInvoicesLoaded(
          all: _all,
          filtered: _all,
          typeFilter: 'all',
          totalIncoming: incoming,
          totalOutgoing: outgoing,
          todayCount: today,
        ),
      );
    } catch (e) {
      emit(BillInvoicesError(e.toString()));
    }
  }

  void filterByType(String type) {
    if (state is! BillInvoicesLoaded) return;
    final s = state as BillInvoicesLoaded;
    final filtered = type == 'all'
        ? _all
        : _all.where((b) => b.invoiceType == type).toList();
    emit(
      BillInvoicesLoaded(
        all: _all,
        filtered: filtered,
        typeFilter: type,
        totalIncoming: s.totalIncoming,
        totalOutgoing: s.totalOutgoing,
        todayCount: s.todayCount,
      ),
    );
  }

  Future<void> createBillInvoice(Map<String, dynamic> data) async {
    try {
      await _repo.ensureTable();
      await _repo.createBillInvoice(data);
      await load();
    } catch (e) {
      emit(BillInvoicesError(e.toString()));
    }
  }

  Future<int> createBillInvoiceAndGetId(Map<String, dynamic> data) async {
    await _repo.ensureTable();
    final id = await _repo.createBillInvoice(data);
    await load();
    return id;
  }

  Future<void> deleteBillInvoice(int id) async {
    try {
      await _repo.deleteBillInvoice(id);
      await load();
    } catch (e) {
      emit(BillInvoicesError(e.toString()));
    }
  }

  Future<void> printBillInvoice(BillInvoice invoice) async {
    try {
      final pdfData = await _repo.generateBillInvoicePDF(invoice);
      await Printing.layoutPdf(onLayout: (_) async => pdfData);
    } catch (e) {
      emit(BillInvoicesError('فشل في الطباعة: ${e.toString()}'));
    }
  }

  Future<void> updateBillInvoice(int id, Map<String, dynamic> data) async {
    try {
      await _repo.updateBillInvoice(id, data);
      await load();
    } catch (e) {
      emit(BillInvoicesError(e.toString()));
    }
  }

  Future<BillInvoice?> getBillInvoiceById(int id) =>
      _repo.getBillInvoiceById(id);
}
