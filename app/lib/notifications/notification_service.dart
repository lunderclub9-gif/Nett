import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../data/database.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
  Future<void> initialize() async {
    if (!Platform.isAndroid) return;
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await plugin.initialize(const InitializationSettings(android: android));
    await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestExactAlarmsPermission();
  }
  Future<void> scheduleReminder(Reminder reminder) => _schedule(reminder.id.hashCode & 0x7fffffff, reminder.title, reminder.notes ?? 'Échéance NETT', reminder.dueAt, reminder.id);
  Future<void> cancelReminder(String id) async { if (Platform.isAndroid) await plugin.cancel(id.hashCode & 0x7fffffff); }
  Future<void> scheduleTestNotification() => _schedule(0x4e455454, 'Test notification NETT', 'Vérification hors ligne', DateTime.now().add(const Duration(minutes: 2)), 'test');
  Future<void> restore(Iterable<Reminder> reminders) async { for (final reminder in reminders.where((r) => !r.deleted && r.status == 'open')) { await scheduleReminder(reminder); } }
  Future<void> _schedule(int id, String title, String body, DateTime when, String payload) {
    if (!Platform.isAndroid) return Future.error(UnsupportedError('Toast planifié Windows non disponible avec le plugin résolu; MSIX natif restant à intégrer.'));
    return plugin.zonedSchedule(id, title, body, tz.TZDateTime.from(when, tz.local), const NotificationDetails(android: AndroidNotificationDetails('nett_deadlines', 'Échéances NETT', channelDescription: 'Rappels NETT', importance: Importance.high, priority: Priority.high)), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime, payload: payload);
  }
}
