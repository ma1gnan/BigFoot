import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'theme/app_theme.dart';
import 'services/preferences_service.dart';
import 'screens/dashboard_screen.dart';
import 'screens/trail_form_screen.dart';
import 'screens/hike_tracker_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await DatabaseHelper.instance.database;

  final tables = await db.rawQuery(
    "SELECT name FROM sqlite_master WHERE type = 'table'",
  );

  debugPrint('BigFoot database initialized successfully.');
  debugPrint('Database tables: $tables');

  String mode = 'light';
  try {
    mode = (await PreferencesService().loadPreferences()).themeMode;
  } catch (error) {
    debugPrint('Unable to load appearance: $error');
  }
  runApp(BigFootApp(initialThemeMode: mode));
}

class BigFootApp extends StatefulWidget {
  const BigFootApp({super.key, this.initialThemeMode = 'light'});
  final String initialThemeMode;

  @override
  State<BigFootApp> createState() => _BigFootAppState();
}

class _BigFootAppState extends State<BigFootApp> {
  late String _mode = widget.initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BigFoot',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: switch (_mode) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      },
      home: MainNavigationScreen(onThemeChanged: (mode) {
        setState(() => _mode = mode);
      }),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key, this.onThemeChanged});
  final ValueChanged<String>? onThemeChanged;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  int _dashboardVersion = 0;
  int _historyVersion = 0;

  final List<String> _titles = const [
    'BigFoot',
    'Manage Trails',
    'Hike Tracker',
    'My Activity',
    'Settings',
  ];

  void _onDestinationSelected(int index) {
    setState(() {
      if (index == 0 && _selectedIndex != 0) {
        _dashboardVersion++;
      }

      if (index == 3 && _selectedIndex != 3) {
        _historyVersion++;
      }

      _selectedIndex = index;
    });
  }

  void _onTrailSaved() {
    setState(() {
      _dashboardVersion++;
      _selectedIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_selectedIndex])),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            DashboardScreen(key: ValueKey(_dashboardVersion)),
            TrailFormScreen(onSaved: _onTrailSaved),
            const HikeTrackerScreen(),
            HistoryScreen(key: ValueKey(_historyVersion)),
            SettingsScreen(onThemeChanged: widget.onThemeChanged),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.landscape_outlined),
            selectedIcon: Icon(Icons.landscape),
            label: 'Trails',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_walk),
            label: 'Track',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Activity'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
