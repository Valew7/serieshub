import 'package:flutter/material.dart';
import 'nm_client.dart';
import 'home_screen.dart';
import 'doramas_screen.dart';

final client = NmClient();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await client.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SeriesHub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0B0F),
        colorScheme: const ColorScheme.dark(primary: Color(0xFFE50914)),
        useMaterial3: true,
      ),
      home: const Root(),
    );
  }
}

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: const [HomeScreen(), DoramasScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        backgroundColor: const Color(0xFF141418),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.play_circle_outline), label: 'Series'),
          NavigationDestination(icon: Icon(Icons.favorite_border), label: 'Doramas'),
        ],
      ),
    );
  }
}