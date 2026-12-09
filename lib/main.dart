import 'package:material_ui/material_ui.dart';

import 'data/database.dart';

// Phase 0 only: opens the database, seeds the catalog on first run and lists
// the makes. Replaced by the real app shell in Phase 1.
void main() {
  runApp(const MakesApp());
}

class MakesApp extends StatelessWidget {
  const MakesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CarVitals',
      home: MakesPage(),
    );
  }
}

class MakesPage extends StatefulWidget {
  const MakesPage({super.key});

  @override
  State<MakesPage> createState() => _MakesPageState();
}

class _MakesPageState extends State<MakesPage> {
  late final AppDatabase _db = AppDatabase();
  late final Future<List<CarMake>> _makes = _db.allMakes();

  @override
  void dispose() {
    _db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Makes')),
      body: FutureBuilder<List<CarMake>>(
        future: _makes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final makes = snapshot.data;
          if (makes == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('${makes.length} makes'),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: makes.length,
                  itemBuilder: (context, i) =>
                      ListTile(title: Text(makes[i].name)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
