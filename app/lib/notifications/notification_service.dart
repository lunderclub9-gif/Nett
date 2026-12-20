import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../data/database.dart';

class NotificationStatus {
  final bool? notificationsAllowed;
  final bool? exactAlarmsAllowed;
  final String batteryGuidance;
  final int scheduledAlerts;
  const NotificationStatus({required this.notificationsAllowed, required this.exactAlarmsAllowed, required this.batteryGuidance, required this.scheduledAlerts});
}

class NotificationService {
  final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
  final Set<int> _scheduled = <int>{};

  Future<void> initialize() async {
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const windows = WindowsInitializationSettings(appName: 'NETT', appUserModelId: 'LunderClub.NETT', guid: '2d5eeac5-ef3d-4e4d-9e9d-000000000001');
    await plugin.initialize(settings: InitializationSettings(android: android, windows: windows));
    if (Platform.isAndroid) {
      await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestExactAlarmsPermission();
    }
  }

  Future<NotificationStatus> status() async {
    bool? notificationsAllowed;
    bool? exactAlarmsAllowed;
    if (Platform.isAndroid) {
      final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      notificationsAllowed = await android?.areNotificationsEnabled();
      exactAlarmsAllowed = await android?.canScheduleExactNotifications();
    }
    return NotificationStatus(notificationsAllowed: notificationsAllowed, exactAlarmsAllowed: exactAlarmsAllowed, batteryGuidance: 'Autorisez les notifications et excluez NETT de l’optimisation batterie pour réduire les retards.', scheduledAlerts: _scheduled.length);
  }

  Future<void> scheduleReminder(Reminder reminder) => _schedule(reminder.id.hashCode & 0x7fffffff, reminder.title, reminder.notes ?? 'Échéance NETT', reminder.dueAt, reminder.id);
  Future<void> cancelReminder(String id) async { final notificationId = id.hashCode & 0x7fffffff; await plugin.cancel(id: notificationId); _scheduled.remove(notificationId); }
  Future<void> scheduleTestNotification() => _schedule(0x4e455454, 'Test notification NETT', 'Vérification hors ligne', DateTime.now().add(const Duration(minutes: 2)), 'test');
  Future<void> restore(Iterable<Reminder> reminders) async { for (final reminder in reminders.where((r) => !r.deleted && r.status == 'open')) { await scheduleReminder(reminder); } }

  Future<void> _schedule(int id, String title, String body, DateTime when, String payload) async {
    final scheduledDate = tz.TZDateTime.from(when, tz.local);
    if (Platform.isWindows) {
      final windows = plugin.resolvePlatformSpecificImplementation<FlutterLocalNotificationsWindows>();
      if (windows == null) throw StateError('FlutterLocalNotificationsWindows indisponible');
      await windows.zonedSchedule(id: id, title: title, body: body, scheduledDate: scheduledDate, payload: payload, notificationDetails: const WindowsNotificationDetails(duration: WindowsNotificationDuration.long));
    } else if (Platform.isAndroid) {
      await plugin.zonedSchedule(id: id, title: title, body: body, scheduledDate: scheduledDate, notificationDetails: const NotificationDetails(android: AndroidNotificationDetails('nett_deadlines', 'Échéances NETT', channelDescription: 'Rappels NETT', importance: Importance.high, priority: Priority.high)), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, payload: payload);
    } else {
      throw UnsupportedError('Plateforme de notification non supportée');
    }
    _scheduled.add(id);
  }
}
