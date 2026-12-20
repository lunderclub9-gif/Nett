// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:uuid/uuid.dart';
import 'data/database.dart';
import 'data/sync_service.dart';
import 'notifications/notification_service.dart';

const graphite = Color(0xFF161A1D);
const concrete = Color(0xFFF2F0EB);
const orange = Color(0xFFFF6B2C);
const steel = Color(0xFF5C6770);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_DZ');
  final database = NettDatabase();
  final notifications = NotificationService();
  await notifications.initialize();
  runApp(NettApp(database: database, notifications: notifications));
}

class NettApp extends StatelessWidget {
  final NettDatabase database;
  final NotificationService notifications;
  const NettApp({required this.database, required this.notifications, super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'NETT', locale: const Locale('fr', 'DZ'),
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: concrete,
      colorScheme: ColorScheme.fromSeed(seedColor: orange),
      appBarTheme: const AppBarTheme(backgroundColor: graphite, foregroundColor: Colors.white)),
    home: ReminderPage(database: database, notifications: notifications),
  );
}

class ReminderPage extends StatefulWidget {
  final NettDatabase database;
  final NotificationService notifications;
  const ReminderPage({required this.database, required this.notifications, super.key});
  @override State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  late final SyncService sync;
  int pending = 0;
  String? lastSync;
  String status = 'Hors ligne possible';
  bool busy = false;
  NotificationStatus? notificationStatus;

  @override
  void initState() {
    super.initState();
    sync = SyncService(widget.database, Uri.parse(const String.fromEnvironment(
      'NETT_API_URL', defaultValue: 'http://10.0.2.2:8000')));
    _refreshState();
    _refreshNotificationStatus();
  }

  Future<void> _refreshNotificationStatus() async {
    final value = await widget.notifications.status();
    if (mounted) setState(() => notificationStatus = value);
  }

  Future<void> _refreshState() async {
    final count = await widget.database.pendingCount();
    final setting = await (widget.database.select(widget.database.settings)
      ..where((s) => s.key.equals('last_sync_at'))).getSingleOrNull();
    if (mounted) setState(() { pending = count; lastSync = setting?.value; });
  }

  Future<void> _save(Reminder? old) async {
    final title = TextEditingController(text: old?.title ?? '');
    final notes = TextEditingController(text: old?.notes ?? '');
    DateTime due = old?.dueAt ?? DateTime.now().add(const Duration(days: 1));
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialog) => AlertDialog(
        title: Text(old == null ? 'Nouvelle échéance' : 'Modifier l’échéance'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Titre')),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
          ListTile(
            title: Text('Date : ${due.day.toString().padLeft(2, '0')}/${due.month.toString().padLeft(2, '0')}/${due.year}'),
            trailing: const Icon(Icons.calendar_month),
            onTap: () async {
              final picked = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime(2100), initialDate: due, locale: const Locale('fr', 'DZ'));
              if (picked != null) setDialog(() => due = DateTime(picked.year, picked.month, picked.day, 9));
            },
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(onPressed: () async {
            if (title.text.trim().isEmpty) return;
            final id = old?.id ?? const Uuid().v4();
            await widget.database.saveReminderWithOutbox(id: id, title: title.text.trim(), dueAt: due, notes: notes.text.trim().isEmpty ? null : notes.text.trim(), expectedVersion: old?.version);
            await widget.notifications.cancelReminder(id);
            final saved = await (widget.database.select(widget.database.reminders)..where((r) => r.id.equals(id))).getSingle();
            await widget.notifications.scheduleReminder(saved);
            await _refreshNotificationStatus();
            if (context.mounted) Navigator.pop(context, true);
          }, child: const Text('Enregistrer')),
        ],
      )),
    );
    title.dispose(); notes.dispose();
    if (result == true) _refreshState();
  }

  Future<void> _sync() async {
    if (busy) return;
    setState(() { busy = true; status = 'Synchronisation…'; });
    try {
      final result = await sync.sync();
      if (mounted) setState(() => status = result.conflicts.isEmpty ? 'Synchronisé' : '${result.conflicts.length} conflit(s) à choisir');
    } catch (_) {
      if (mounted) setState(() => status = 'Serveur indisponible — données locales conservées');
    } finally {
      await _refreshState();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('NETT · Échéances'), actions: [
      IconButton(onPressed: busy ? null : _sync, icon: const Icon(Icons.sync)),
      IconButton(onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        await widget.notifications.scheduleTestNotification();
        if (!mounted) return;
        messenger.showSnackBar(const SnackBar(content: Text('Notification programmée dans 2 minutes. Fermez l’application pour vérifier.')));
      }, tooltip: 'Tester la notification', icon: const Icon(Icons.notifications_active)),
    ]),
    body: StreamBuilder<List<Reminder>>(
      stream: widget.database.select(widget.database.reminders).watch(),
      builder: (context, snapshot) {
        final reminders = snapshot.data ?? const <Reminder>[];
        return ListView(padding: const EdgeInsets.all(16), children: [
        Container(height: 8, decoration: const BoxDecoration(color: orange, borderRadius: BorderRadius.all(Radius.circular(8)))),
        const SizedBox(height: 16),
        Text('Vos échéances', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: graphite)),
        Text(status, style: const TextStyle(color: steel)),
        Card(child: ListTile(leading: const Icon(Icons.cloud_outlined), title: Text(lastSync == null ? 'Jamais synchronisé' : 'Dernière sync : $lastSync'), subtitle: Text('$pending opération(s) en attente dans la file locale'))),
        if (notificationStatus != null) Card(child: ListTile(
          leading: const Icon(Icons.notifications_active_outlined),
          title: Text('Notifications : ${notificationStatus!.notificationsAllowed == false ? 'refusées' : 'autorisées ou à vérifier'}'),
          subtitle: Text('Alarmes exactes : ${notificationStatus!.exactAlarmsAllowed == false ? 'non autorisées (mode inexact)' : 'autorisées ou à vérifier'}\n${notificationStatus!.batteryGuidance}\nAlertes planifiées dans cette session : ${notificationStatus!.scheduledAlerts}'),
          isThreeLine: true,
        )),
        if (snapshot.hasError) Text('Erreur SQLite : ${snapshot.error}') else ...reminders.where((r) => !r.deleted).map((r) => Card(child: ListTile(title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${r.dueAt.day.toString().padLeft(2, '0')}/${r.dueAt.month.toString().padLeft(2, '0')}/${r.dueAt.year}${r.notes == null ? '' : '\n${r.notes}'}'), isThreeLine: r.notes != null, trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _save(r)), onTap: () => _save(r)))),
        if (!snapshot.hasData || reminders.where((r) => !r.deleted).isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Aucune échéance locale'))),
      ]);
      },
    ),
    floatingActionButton: FloatingActionButton(backgroundColor: orange, foregroundColor: Colors.white, onPressed: () => _save(null), child: const Icon(Icons.add)),
  );

  @override void dispose() { widget.database.close(); super.dispose(); }
}
