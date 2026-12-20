import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nett/data/database.dart';
import 'package:nett/main.dart';
import 'package:nett/notifications/notification_service.dart';

void main() {
  testWidgets('affiche le statut de synchronisation local', (tester) async {
    final database = NettDatabase.forTesting(NativeDatabase.memory());
    await tester.pumpWidget(NettApp(database: database, notifications: NotificationService()));
    await tester.pumpAndSettle();
    expect(find.text('Hors ligne possible'), findsOneWidget);
    expect(find.textContaining('opération(s) en attente'), findsOneWidget);
    await database.close();
  });
}
