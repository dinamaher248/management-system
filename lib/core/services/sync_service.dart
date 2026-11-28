import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../database/database_service.dart';
import 'inventory_service.dart';

/// Represents a package of changes exported from one node to be imported by the other.
class SyncPackage {
  final String packageId;
  final String sourceNodeId;
  final String exportedAt;
  final int eventCount;
  final List<Map<String, dynamic>> events;

  const SyncPackage({
    required this.packageId,
    required this.sourceNodeId,
    required this.exportedAt,
    required this.eventCount,
    required this.events,
  });

  Map<String, dynamic> toMap() => {
        'package_id': packageId,
        'source_node_id': sourceNodeId,
        'exported_at': exportedAt,
        'event_count': eventCount,
        'events': events,
      };

  String toJson() => jsonEncode(toMap());

  factory SyncPackage.fromMap(Map<String, dynamic> map) {
    return SyncPackage(
      packageId: map['package_id'] as String,
      sourceNodeId: map['source_node_id'] as String,
      exportedAt: map['exported_at'] as String,
      eventCount: (map['event_count'] as num).toInt(),
      events: (map['events'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  factory SyncPackage.fromJson(String jsonStr) =>
      SyncPackage.fromMap(jsonDecode(jsonStr) as Map<String, dynamic>);
}

/// Result of importing a SyncPackage.
class SyncImportResult {
  final String packageId;
  final int totalEvents;
  final int appliedCount;
  final int skippedDuplicateCount;
  final int quarantinedConflictCount;
  final List<String> quarantinedErrors;

  const SyncImportResult({
    required this.packageId,
    required this.totalEvents,
    required this.appliedCount,
    required this.skippedDuplicateCount,
    required this.quarantinedConflictCount,
    required this.quarantinedErrors,
  });

  bool get isSuccessful => quarantinedConflictCount == 0;
}

class SyncService {
  final DatabaseService _db;
  final InventoryService _inventory;
  final String nodeId;

  SyncService(
    this._db,
    this._inventory, {
    this.nodeId = 'A',
  });

  /// Exports all pending events from `sync_outbox` into a portable [SyncPackage].
  /// Marks exported rows as 'exported'.
  Future<SyncPackage> exportPendingPackage() async {
    final now = DateTime.now().toIso8601String();
    final input = 'PKG_${now}_${math.Random().nextInt(999999)}';
    final pkgId =
        'PKG_${sha256.convert(utf8.encode(input)).toString().substring(0, 16).toUpperCase()}';

    final rows = await _db.query(
      "SELECT * FROM sync_outbox WHERE status = 'pending' ORDER BY id ASC",
    );

    final events = rows.map((r) {
      return {
        'event_id': r['event_id'] as String,
        'event_type': r['event_type'] as String,
        'source_node_id': r['node_id'] as String,
        'payload': jsonDecode(r['payload'] as String) as Map<String, dynamic>,
        'created_at': r['created_at'] as String,
      };
    }).toList();

    // Mark as exported in outbox
    if (rows.isNotEmpty) {
      await _db.runInTransaction((txn) async {
        for (final r in rows) {
          await txn.update(
            'sync_outbox',
            {
              'status': 'exported',
              'exported_at': now,
            },
            where: 'id = ?',
            whereArgs: [r['id']],
          );
        }
      });
    }

    return SyncPackage(
      packageId: pkgId,
      sourceNodeId: nodeId,
      exportedAt: now,
      eventCount: events.length,
      events: events,
    );
  }

  /// Ingests and applies a [SyncPackage] from the peer node idempotently.
  Future<SyncImportResult> importPackage(SyncPackage package) async {
    int applied = 0;
    int duplicates = 0;
    int conflicts = 0;
    final errors = <String>[];

    for (final event in package.events) {
      final eventId = event['event_id'] as String;
      final eventType = event['event_type'] as String;
      final payload = Map<String, dynamic>.from(event['payload'] as Map);
      final sourceNode = event['source_node_id'] as String;

      // 1. Idempotency check: if already processed, skip safely
      final alreadyDone = await _db.syncEventAlreadyProcessed(eventId);
      if (alreadyDone) {
        duplicates++;
        continue;
      }

      // 2. Attempt applying event
      try {
        await _inventory.processSyncEvent(
          eventId: eventId,
          eventType: eventType,
          payload: payload,
          sourceNode: sourceNode,
        );
        applied++;
      } on ConflictException catch (e) {
        conflicts++;
        errors.add('Conflict on $eventId: ${e.message}');
      } catch (e) {
        conflicts++;
        errors.add('Error on $eventId: $e');
      }
    }

    return SyncImportResult(
      packageId: package.packageId,
      totalEvents: package.events.length,
      appliedCount: applied,
      skippedDuplicateCount: duplicates,
      quarantinedConflictCount: conflicts,
      quarantinedErrors: errors,
    );
  }

  /// Returns count of pending outbox events waiting to be synced.
  Future<int> getPendingOutboxCount() async {
    final rows = await _db.query(
      "SELECT COUNT(*) AS c FROM sync_outbox WHERE status = 'pending'",
    );
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  /// Returns count of quarantined inbox events requiring attention.
  Future<int> getQuarantinedInboxCount() async {
    final rows = await _db.query(
      "SELECT COUNT(*) AS c FROM sync_inbox WHERE status = 'quarantined'",
    );
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}

