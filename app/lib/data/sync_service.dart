import 'dart:convert';
import 'package:http/http.dart' as http;
import 'database.dart';

class SyncConflict {
  final String recordId;
  final Map<String, dynamic> local;
  final Map<String, dynamic> server;
  const SyncConflict(this.recordId, this.local, this.server);
}

class SyncResult {
  final DateTime completedAt;
  final int pushed;
  final int pending;
  final List<SyncConflict> conflicts;
  const SyncResult(this.completedAt, this.pushed, this.pending, this.conflicts);
}

class SyncService {
  final NettDatabase database;
  final Uri baseUrl;
  final http.Client client;
  bool _running = false;
  SyncService(this.database, this.baseUrl, {http.Client? client}) : client = client ?? http.Client();

  Future<SyncResult> sync() async {
    if (_running) return SyncResult(DateTime.now(), 0, await database.pendingCount(), const []);
    _running = true;
    try {
      final pending = await database.select(database.outbox).get();
      final operations = pending.map((row) => {
        'operation_id': row.operationId, 'record_id': row.recordId, 'kind': row.kind,
        'payload': jsonDecode(row.payload), 'version': row.version,
      }).toList();
      var pushed = 0; final conflicts = <SyncConflict>[];
      if (operations.isNotEmpty) {
        final response = await client.post(baseUrl.resolve('/api/sync/push'), headers: {'content-type': 'application/json'}, body: jsonEncode(operations));
        if (response.statusCode < 200 || response.statusCode >= 300) throw Exception('Synchronisation push ${response.statusCode}');
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        pushed = (body['applied'] as num?)?.toInt() ?? 0;
        for (final conflict in (body['conflicts'] as List<dynamic>? ?? const [])) {
          conflicts.add(SyncConflict(conflict['record_id'] as String, Map<String, dynamic>.from(conflict['local']), Map<String, dynamic>.from(conflict['server'])));
        }
        final conflictIds = conflicts.map((c) => c.recordId).toSet();
        await database.transaction(() async {
          for (final row in pending.where((r) => !conflictIds.contains(r.recordId))) {
            await (database.delete(database.outbox)..where((o) => o.operationId.equals(row.operationId))).go();
          }
        });
      }
      final settings = await (database.select(database.settings)..where((s) => s.key.equals('sync_cursor'))).getSingleOrNull();
      final pulled = await client.get(baseUrl.resolve('/api/sync/pull${settings == null ? '' : '?since=${Uri.encodeQueryComponent(settings.value)}'}'));
      if (pulled.statusCode < 200 || pulled.statusCode >= 300) throw Exception('Synchronisation pull ${pulled.statusCode}');
      final payload = jsonDecode(pulled.body) as Map<String, dynamic>;
      for (final change in (payload['changes'] as List<dynamic>? ?? const [])) {
        final item = Map<String, dynamic>.from(change as Map);
        await database.keepServerChange(item['id'] as String, item['kind'] as String,
            Map<String, dynamic>.from(item['payload'] as Map), (item['version'] as num).toInt());
      }
      await database.into(database.settings).insertOnConflictUpdate(SettingsCompanion.insert(key: 'sync_cursor', value: payload['cursor'] as String, updatedAt: DateTime.now().toUtc()));
      await database.into(database.settings).insertOnConflictUpdate(SettingsCompanion.insert(key: 'last_sync_at', value: DateTime.now().toUtc().toIso8601String(), updatedAt: DateTime.now().toUtc()));
      return SyncResult(DateTime.now(), pushed, await database.pendingCount(), conflicts);
    } finally { _running = false; }
  }
}
