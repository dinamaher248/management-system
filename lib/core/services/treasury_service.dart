import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../database/database_service.dart';

String _generateRef(String prefix) {
  final input =
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(999999)}';
  final digest = sha256.convert(utf8.encode(input));
  return '${prefix}_${digest.toString().substring(0, 16).toUpperCase()}';
}

/// Models a Treasury (Cashbox / الخزينة) entry.
class TreasuryEntry {
  final int id;
  final String transactionRef;
  final String transactionType;
  final double amount;
  final int? relatedId;
  final String? relatedType;
  final int? driverId;
  final String? notes;
  final String date;
  final int? createdBy;
  final String createdAt;

  const TreasuryEntry({
    required this.id,
    required this.transactionRef,
    required this.transactionType,
    required this.amount,
    this.relatedId,
    this.relatedType,
    this.driverId,
    this.notes,
    required this.date,
    this.createdBy,
    required this.createdAt,
  });

  factory TreasuryEntry.fromMap(Map<String, dynamic> map) {
    return TreasuryEntry(
      id: map['id'] as int,
      transactionRef: map['transaction_ref'] as String,
      transactionType: map['transaction_type'] as String,
      amount: (map['amount'] as num).toDouble(),
      relatedId: map['related_id'] as int?,
      relatedType: map['related_type'] as String?,
      driverId: map['driver_id'] as int?,
      notes: map['notes'] as String?,
      date: map['date'] as String,
      createdBy: map['created_by'] as int?,
      createdAt: map['created_at'] as String,
    );
  }

  String get typeLabel {
    switch (transactionType) {
      case 'collection':
        return 'تحصيل عميل';
      case 'supplier_payment':
        return 'سداد مورد';
      case 'expense':
        return 'مصروف عام';
      case 'driver_advance':
        return 'سلفة / عهدة سائق';
      case 'driver_settlement':
        return 'تسوية عهدة سائق';
      case 'capital_deposit':
        return 'إيداع رأس مال';
      case 'withdrawal':
        return 'مسحوبات';
      case 'sale_return_refund':
        return 'استرداد مرتجع مبيعات';
      case 'purchase_return_refund':
        return 'تحصيل مرتجع مشتريات';
      default:
        return transactionType;
    }
  }
}

/// Models a Driver Custody / Advance record (عهدة أو سلفة سائق).
class DriverCustodyRecord {
  final int id;
  final String custodyRef;
  final int driverId;
  final String driverName;
  final int? hubId;
  final String type; // 'advance', 'expense_reimbursement', 'collection_handover', 'settlement'
  final double amount;
  final String date;
  final String? notes;
  final String status; // 'pending', 'settled'
  final String createdAt;

  const DriverCustodyRecord({
    required this.id,
    required this.custodyRef,
    required this.driverId,
    required this.driverName,
    this.hubId,
    required this.type,
    required this.amount,
    required this.date,
    this.notes,
    required this.status,
    required this.createdAt,
  });

  factory DriverCustodyRecord.fromMap(Map<String, dynamic> map) {
    return DriverCustodyRecord(
      id: map['id'] as int,
      custodyRef: map['custody_ref'] as String,
      driverId: map['driver_id'] as int,
      driverName: map['driver_name'] as String,
      hubId: map['hub_id'] as int?,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
      notes: map['notes'] as String?,
      status: map['status'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'advance':
        return 'سلفة سائق';
      case 'expense_reimbursement':
        return 'عهدة نثريات وسيارة';
      case 'collection_handover':
        return 'توريد تحصيلات للخزينة';
      case 'settlement':
        return 'تسوية نهائية';
      default:
        return type;
    }
  }
}

class TreasuryService {
  final DatabaseService _db;

  TreasuryService(this._db);

  /// Current net balance inside the central treasury.
  Future<double> getBalance() => _db.getTreasuryBalance();

  /// Record a treasury cash transaction.
  Future<int> recordTransaction({
    required String type,
    required double amount,
    required String date,
    int? relatedId,
    String? relatedType,
    int? driverId,
    String? notes,
    int? createdBy,
  }) async {
    final now = DateTime.now().toIso8601String();
    final ref = _generateRef('TRZ');

    return _db.insert('treasury_transactions', {
      'transaction_ref': ref,
      'transaction_type': type,
      'amount': amount,
      'related_id': relatedId,
      'related_type': relatedType,
      'driver_id': driverId,
      'notes': notes,
      'date': date,
      'created_by': createdBy,
      'created_at': now,
    });
  }

  /// Get recent treasury transaction history.
  Future<List<TreasuryEntry>> getTransactions({
    String? fromDate,
    String? toDate,
    String? type,
    int limit = 200,
  }) async {
    final whereClauses = <String>[];
    final args = <Object?>[];

    if (fromDate != null) {
      whereClauses.add('date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('date <= ?');
      args.add(toDate);
    }
    if (type != null && type != 'all') {
      whereClauses.add('transaction_type = ?');
      args.add(type);
    }

    final where =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';
    final rows = await _db.query(
      'SELECT * FROM treasury_transactions $where ORDER BY date DESC, id DESC LIMIT $limit',
      args,
    );

    return rows.map((r) => TreasuryEntry.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  /// Record an advance or custody given to a driver/employee.
  /// Deducts cash from the treasury automatically.
  Future<int> giveDriverAdvance({
    required int driverId,
    required String driverName,
    int? hubId,
    required double amount,
    required String date,
    String? notes,
    int? createdBy,
  }) async {
    assert(amount > 0);
    final ref = _generateRef('CST');
    final now = DateTime.now().toIso8601String();
    late int id;

    await _db.runInTransaction((txn) async {
      id = await txn.insert('driver_custodies', {
        'custody_ref': ref,
        'driver_id': driverId,
        'driver_name': driverName,
        'hub_id': hubId,
        'type': 'advance',
        'amount': amount,
        'date': date,
        'notes': notes,
        'status': 'pending',
        'created_at': now,
      });

      // Deduct from Treasury
      await txn.insert('treasury_transactions', {
        'transaction_ref': _generateRef('TRZ-OUT'),
        'transaction_type': 'driver_advance',
        'amount': -amount,
        'related_id': id,
        'related_type': 'driver_custody',
        'driver_id': driverId,
        'notes': 'سلفة سائق: $driverName ($ref)',
        'date': date,
        'created_by': createdBy,
        'created_at': now,
      });
    });

    return id;
  }

  /// Settle or close a driver's custody/advance (when returned to treasury or deducted).
  Future<void> settleDriverCustody({
    required int custodyId,
    required double settledAmount,
    required String date,
    String? notes,
    int? createdBy,
  }) async {
    final now = DateTime.now().toIso8601String();

    await _db.runInTransaction((txn) async {
      await txn.update(
        'driver_custodies',
        {'status': 'settled'},
        where: 'id = ?',
        whereArgs: [custodyId],
      );

      // Add back to Treasury
      await txn.insert('treasury_transactions', {
        'transaction_ref': _generateRef('TRZ-IN'),
        'transaction_type': 'driver_settlement',
        'amount': settledAmount,
        'related_id': custodyId,
        'related_type': 'driver_custody',
        'notes': 'تسوية عهدة سائق: $notes',
        'date': date,
        'created_by': createdBy,
        'created_at': now,
      });
    });
  }

  /// Get driver custodies list.
  Future<List<DriverCustodyRecord>> getDriverCustodies({
    int? driverId,
    String? status,
  }) async {
    final where = <String>[];
    final args = <Object?>[];

    if (driverId != null) {
      where.add('driver_id = ?');
      args.add(driverId);
    }
    if (status != null && status != 'all') {
      where.add('status = ?');
      args.add(status);
    }

    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await _db.query(
      'SELECT * FROM driver_custodies $whereSql ORDER BY date DESC, id DESC',
      args,
    );

    return rows.map((r) => DriverCustodyRecord.fromMap(Map<String, dynamic>.from(r))).toList();
  }
}
