import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../models/student_profile.dart';
import '../services/auth_service.dart';
import '../services/local_storage_service.dart';
import 'account_setup_page.dart';
import 'login_page.dart';
import 'portfolio_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    this.authService = const AuthService(),
    this.storageService = const LocalStorageService(),
    this.isDark = false,
    this.onThemeChanged,
    super.key,
  });

  final AuthService authService;
  final LocalStorageService storageService;
  final bool isDark;
  final ValueChanged<bool>? onThemeChanged;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  bool _setupComplete = false;
  String? _studentId;
  String _preferredLoginStudentId = StudentProfile.rayhanId;
  StudentProfile? _activeProfile;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final complete = await widget.authService.isSetupComplete;
    final session = complete ? await widget.authService.restoreSession() : null;
    final profile = session != null ? await _loadProfileFor(session) : null;
    if (!mounted) return;
    setState(() {
      _setupComplete = complete;
      _studentId = profile != null ? session : null;
      _activeProfile = profile;
      _loading = false;
    });
  }

  Future<StudentProfile?> _loadProfileFor(String studentId) async {
    try {
      return await widget.storageService.getProfile(studentId) ??
          StudentData.defaultProfileFor(studentId);
    } catch (_) {
      return StudentData.defaultProfileFor(studentId);
    }
  }

  void _onSetupComplete() => setState(() => _setupComplete = true);

  Future<void> _onLogin(String studentId) async {
    final profile = await _loadProfileFor(studentId);
    if (!mounted) return;
    setState(() {
      _studentId = studentId;
      _activeProfile = profile;
    });
  }

  Future<void> _logout({String? nextStudentId}) async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() {
      _studentId = null;
      _activeProfile = null;
      if (nextStudentId != null) {
        _preferredLoginStudentId = nextStudentId;
      }
    });
  }

  /// Bascule clair/sombre utilisée par le bouton lune/soleil des pages.
  VoidCallback? get _toggleTheme => widget.onThemeChanged == null
      ? null
      : () => widget.onThemeChanged!(!widget.isDark);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_setupComplete) {
      return AccountSetupPage(
        authService: widget.authService,
        isDark: widget.isDark,
        onToggleTheme: _toggleTheme,
        onComplete: _onSetupComplete,
      );
    }
    if (_studentId == null || _activeProfile == null) {
      return LoginPage(
        authService: widget.authService,
        initialStudentId: _preferredLoginStudentId,
        isDark: widget.isDark,
        onToggleTheme: _toggleTheme,
        onLogin: _onLogin,
      );
    }
    return PortfolioPage(
      key: ValueKey('portfolio-${_activeProfile!.studentId}'),
      profile: _activeProfile!,
      authService: widget.authService,
      onLogout: () => _logout(nextStudentId: _studentId),
      onSwitchStudent: (targetId) => _logout(nextStudentId: targetId),
      onProfileUpdated: (updated) => setState(() => _activeProfile = updated),
      isDark: widget.isDark,
      onToggleTheme: _toggleTheme,
      onThemeChanged: widget.onThemeChanged,
    );
  }
}
