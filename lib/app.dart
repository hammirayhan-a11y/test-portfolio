import 'package:flutter/material.dart';

import 'pages/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/local_storage_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

/// Racine de l'application.
///
/// Comme dans l'Atelier 9, MyApp est un StatefulWidget qui conserve le
/// paramètre global (thème sombre) et le transmet aux pages par callbacks.
class MyApp extends StatefulWidget {
  const MyApp({
    this.authService = const AuthService(),
    this.storageService = const LocalStorageService(),
    this.settingsService = const SettingsService(),
    super.key,
  });

  final AuthService authService;
  final LocalStorageService storageService;
  final SettingsService settingsService;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final darkMode = await widget.settingsService.loadDarkMode();
    if (!mounted) return;
    setState(() => _darkMode = darkMode);
  }

  Future<void> _changeTheme(bool darkMode) async {
    setState(() => _darkMode = darkMode);
    await widget.settingsService.saveDarkMode(darkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyPortfolio — Mon portfolio étudiant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: AuthGate(
        authService: widget.authService,
        storageService: widget.storageService,
        isDark: _darkMode,
        onThemeChanged: _changeTheme,
      ),
    );
  }
}
