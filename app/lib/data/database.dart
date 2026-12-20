import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

class Vehicles extends Table {
  TextColumn get id => text()();
  TextColumn get registration => text()();
  TextColumn get model => text().nullable()();
  IntColumn get odometer => integer().nullable()();
  DateTimeColumn get inspectionDate => dateTime().nullable()();
  DateTimeColumn get insuranceDate => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  @override Set<Column> get primaryKey => {id};
}

class Reminders extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get dueAt => dateTime()();
  TextColumn get reminderType => text().withDefault(const Constant('deadline'))();
  TextColumn get status => text().withDefault(const Constant('open'))();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  @override Set<Column> get primaryKey => {id};
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();
  @override Set<Column> get primaryKey => {key};
}

class Outbox extends Table {
  TextColumn get operationId => text()();
  TextColumn get recordId => text()();
  TextColumn get kind => text()();
  TextColumn get payload => text()();
  IntColumn get version => integer()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  @override Set<Column> get primaryKey => {operationId};
}

class ConflictRecords extends Table {
  TextColumn get id => text()();
  TextColumn get recordId => text()();
  TextColumn get localPayload => text()();
  TextColumn get serverPayload => text()();
  DateTimeColumn get createdAt => dateTime()();
  @override Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Vehicles, Reminders, Settings, Outbox, ConflictRecords])
class NettDatabase extends _$NettDatabase {
  NettDatabase() : super(_openConnection());
  NettDatabase.forTesting(super.executor);
  @override int get schemaVersion => 1;

  Future<int> pendingCount() async => (select(outbox)).get().then((rows) => rows.length);
  Stream<List<ConflictRecord>> watchConflicts() => select(conflictRecords).watch();

  Future<void> chooseConflict(ConflictRecord conflict, bool useServer) async {
    await transaction(() async {
      if (useServer) {
        final server = jsonDecode(conflict.serverPayload) as Map<String, dynamic>;
        await (delete(outbox)..where((o) => o.recordId.equals(conflict.recordId))).go();
        await keepServerChange(conflict.recordId, 'reminder', server, 1);
      }
      await (delete(conflictRecords)..where((c) => c.id.equals(conflict.id))).go();
    });
  }

  Future<void> keepServerChange(String recordId, String kind, Map<String, dynamic> payload, int version) async {
    final pending = await (select(outbox)..where((o) => o.recordId.equals(recordId))).get();
    if (pending.isNotEmpty) {
      await into(conflictRecords).insertOnConflictUpdate(ConflictRecordsCompanion.insert(
        id: '${recordId}_$version', recordId: recordId,
        localPayload: pending.first.payload, serverPayload: jsonEncode(payload), createdAt: DateTime.now().toUtc(),
      ));
      return;
    }
    if (kind == 'reminder') {
      await into(reminders).insertOnConflictUpdate(RemindersCompanion.insert(
        id: recordId, title: payload['title'] as String, dueAt: DateTime.parse(payload['dueAt'] as String),
        notes: Value(payload['notes'] as String?), reminderType: Value(payload['reminderType'] as String? ?? 'deadline'),
        updatedAt: DateTime.now().toUtc(), version: Value(version),
      ));
    }
  }

  Future<void> saveReminderWithOutbox({required String id, required String title, required DateTime dueAt, String? notes, String reminderType = 'deadline', int? expectedVersion}) async {
    await transaction(() async {
      final current = await (select(reminders)..where((r) => r.id.equals(id))).getSingleOrNull();
      if (expectedVersion != null && current != null && current.version != expectedVersion) throw StateError('CONFLIT_VERSION:$id');
      final version = (current?.version ?? 0) + 1;
      final changedAt = DateTime.now().toUtc();
      await into(reminders).insertOnConflictUpdate(RemindersCompanion.insert(id: id, title: title, dueAt: dueAt.toUtc(), notes: Value(notes), reminderType: Value(reminderType), updatedAt: changedAt, version: Value(version), deleted: const Value(false)));
      await into(outbox).insert(OutboxCompanion.insert(operationId: const Uuid().v4(), recordId: id, kind: 'reminder', payload: jsonEncode({'id': id, 'title': title, 'dueAt': dueAt.toUtc().toIso8601String(), 'notes': notes, 'reminderType': reminderType}), version: version, createdAt: changedAt));
    });
  }

  Future<void> saveVehicleWithOutbox({required String id, required String registration, String? model}) async {
    await transaction(() async {
      final current = await (select(vehicles)..where((v) => v.id.equals(id))).getSingleOrNull();
      final version = (current?.version ?? 0) + 1;
      final changedAt = DateTime.now().toUtc();
      await into(vehicles).insertOnConflictUpdate(VehiclesCompanion.insert(id: id, registration: registration, model: Value(model), updatedAt: changedAt, version: Value(version)));
      await into(outbox).insert(OutboxCompanion.insert(operationId: const Uuid().v4(), recordId: id, kind: 'vehicle', payload: jsonEncode({'id': id, 'registration': registration, 'model': model}), version: version, createdAt: changedAt));
    });
  }
}

LazyDatabase _openConnection() => LazyDatabase(() async { final dir = await getApplicationDocumentsDirectory(); return NativeDatabase.createInBackground(File(p.join(dir.path, 'nett.sqlite'))); });
