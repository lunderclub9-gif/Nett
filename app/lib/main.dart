import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

const graphite = Color(0xFF161A1D);
const concrete = Color(0xFFF2F0EB);
const orange = Color(0xFFFF6B2C);
const steel = Color(0xFF5C6770);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_DZ');
  runApp(const NettApp());
}

class NettApp extends StatelessWidget {
  const NettApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'NETT',
    locale: const Locale('fr', 'DZ'),
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: concrete,
      colorScheme: ColorScheme.fromSeed(seedColor: orange, brightness: Brightness.light),
      fontFamily: 'Inter', appBarTheme: const AppBarTheme(backgroundColor: graphite, foregroundColor: Colors.white)),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState() => _HomePageState(); }
class _HomePageState extends State<HomePage> {
  int index = 0;
  final titles = ['Tableau de bord', 'Échéances', 'Stock', 'Chantiers', 'Plus'];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('NETT · ${titles[index]}'), actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.sync))]),
    body: [const Dashboard(), const Deadlines(), const StockPage(), const JobsPage(), const MorePage()][index],
    floatingActionButton: FloatingActionButton(backgroundColor: orange, foregroundColor: Colors.white, onPressed: () {}, child: const Icon(Icons.add)),
    bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v), destinations: const [
      NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Accueil'),
      NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Échéances'),
      NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Stock'),
      NavigationDestination(icon: Icon(Icons.construction_outlined), selectedIcon: Icon(Icons.construction), label: 'Chantiers'),
      NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'Plus'),
    ]),
  );
}

class Dashboard extends StatelessWidget { const Dashboard({super.key});
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(height: 8, decoration: const BoxDecoration(color: orange, borderRadius: BorderRadius.all(Radius.circular(8)))),
    const SizedBox(height: 18), const Text('Bonjour', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: graphite)),
    const Text('Voici ce qui demande votre intervention.', style: TextStyle(color: steel)), const SizedBox(height: 20),
    const Row(children: [Metric('3', 'En retard', Color(0xFFD64545)), Metric('2', 'Aujourd’hui', orange)]),
    const Row(children: [Metric('7', 'Sous 7 jours', Color(0xFFF2A900)), Metric('12', 'Sous 30 jours', Color(0xFF1F8A5B))]),
    const SizedBox(height: 18), const Text('Ce qui demande mon intervention', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const ActionCard(icon: Icons.description_outlined, title: 'Assurance du véhicule à renouveler', detail: 'Échéance dans 7 jours', color: orange),
    const ActionCard(icon: Icons.inventory_2_outlined, title: 'Résine sous le seuil', detail: 'Dépôt principal · 18 kg disponibles', color: Color(0xFFD64545)),
    const ActionCard(icon: Icons.assignment_late_outlined, title: 'Chantier Bellevue incomplet', detail: '2 matériaux réservés manquants', color: Color(0xFFF2A900)),
  ]);
}
class Metric extends StatelessWidget { final String value, label; final Color color; const Metric(this.value, this.label, this.color, {super.key}); @override Widget build(BuildContext c) => Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: color)), Text(label)])))); }
class ActionCard extends StatelessWidget { final IconData icon; final String title, detail; final Color color; const ActionCard({required this.icon, required this.title, required this.detail, required this.color, super.key}); @override Widget build(BuildContext c) => Card(child: ListTile(leading: CircleAvatar(backgroundColor: color.withOpacity(.14), child: Icon(icon, color: color)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(detail), trailing: const Icon(Icons.chevron_right))); }
class Deadlines extends StatelessWidget { const Deadlines({super.key}); @override Widget build(BuildContext c) => const Center(child: Text('Aucune échéance manquée')); }
class StockPage extends StatelessWidget { const StockPage({super.key}); @override Widget build(BuildContext c) => const Center(child: Text('Stock et mouvements')) ; }
class JobsPage extends StatelessWidget { const JobsPage({super.key}); @override Widget build(BuildContext c) => const Center(child: Text('Chantiers')) ; }
class MorePage extends StatelessWidget { const MorePage({super.key}); @override Widget build(BuildContext c) => const Center(child: Text('Véhicules · Matériel · Documents · Paramètres')) ; }
