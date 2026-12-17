import 'package:flutter/material.dart';

import 'task1/search_screen.dart';
import 'task2/notes_screen.dart';
import 'task3/users_screen.dart';

void main() => runApp(const PhmApp());

class PhmApp extends StatelessWidget {
  const PhmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Модуль 1',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [SearchScreen(), NotesScreen(), UsersScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Пошук'),
          NavigationDestination(icon: Icon(Icons.note), label: 'Нотатки'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Користувачі'),
        ],
      ),
    );
  }
}
