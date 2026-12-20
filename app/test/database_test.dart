import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nett/data/database.dart';

void main() {
  test('un rappel et son outbox sont persistés dans la même base locale', () async {
    final database = NettDatabase.forTesting(NativeDatabase.memory());
    await database.saveReminderWithOutbox(id: 'r-1', title: 'Contrôle technique', dueAt: DateTime(2027, 1, 12, 9));
    final reminder = await (database.select(database.reminders)..where((r) => r.id.equals('r-1'))).getSingle();
    expect(reminder.title, 'Contrôle technique');
    expect(await database.pendingCount(), 1);
    await database.saveReminderWithOutbox(id: 'r-1', title: 'Contrôle déplacé', dueAt: DateTime(2027, 1, 15, 9), expectedVersion: reminder.version);
    expect((await (database.select(database.reminders)..where((r) => r.id.equals('r-1'))).getSingle()).title, 'Contrôle déplacé');
    expect(await database.pendingCount(), 2);
    await database.close();
  });
}
