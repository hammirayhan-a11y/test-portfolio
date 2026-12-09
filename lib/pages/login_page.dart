import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../models/student_profile.dart';
import '../services/auth_service.dart';
import '../services/local_storage_service.dart';
import '../theme/app_colors.dart';
import '../widgets/creative_studio_brand.dart';
import '../widgets/student_avatar.dart';
import '../widgets/theme_mode_button.dart';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    required this.authService,
    required this.onLogin,
    this.initialStudentId = StudentProfile.rayhanId,
    this.isDark = false,
    this.onToggleTheme,
    super.key,
  });

  final AuthService authService;
  final ValueChanged<String> onLogin;
  final String initialStudentId;
  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _storage = LocalStorageService();

  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  late String _selectedStudentId;
  List<StudentProfile> _profiles = StudentData.profiles;
  bool _obscured = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedStudentId =
        StudentData.profiles.any((p) => p.studentId == widget.initialStudentId)
        ? widget.initialStudentId
        : StudentProfile.rayhanId;
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final loaded = <StudentProfile>[];
    for (final profile in StudentData.profiles) {
      final stored = await _storage.getProfile(profile.studentId);
      loaded.add(stored ?? profile);
    }
    if (mounted) {
      setState(() => _profiles = loaded);
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  StudentProfile get _selectedProfile => _profiles.firstWhere(
    (profile) => profile.studentId == _selectedStudentId,
    orElse: () => StudentData.rayhan,
  );

  void _selectStudent(String studentId) {
    if (_selectedStudentId == studentId) return;
    setState(() {
      _selectedStudentId = studentId;
      _error = null;
      _passwordController.clear();
    });
  }

  Future<void> _login() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final studentId = await widget.authService.loginWithStudent(
        studentId: _selectedStudentId,
        password: _passwordController.text,
      );
      widget.onLogin(studentId);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Connexion impossible. Réessayez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLocalResetDialog() async {
    final profile = _selectedProfile;
    final identityController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();
    String? dialogError;
    var saving = false;
    var obscureNew = true;

    final resetDone = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: context.palette.surface,
          title: Text('Réinitialiser (${profile.fullName})'),
          content: SingleChildScrollView(
            child: Form(
              key: dialogFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Cette réinitialisation concerne uniquement le compte de ${profile.fullName}. Confirmez votre nom complet ou identifiant pour définir un nouveau mot de passe personnel.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.palette.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('reset-identity-field'),
                    controller: identityController,
                    decoration: InputDecoration(
                      labelText: 'Nom complet ou identifiant *',
                      hintText: profile.fullName,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Saisissez votre nom complet ou identifiant.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('reset-new-password-field'),
                    controller: newPasswordController,
                    obscureText: obscureNew,
                    decoration: InputDecoration(
                      labelText: 'Nouveau mot de passe *',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setDialogState(() => obscureNew = !obscureNew),
                        icon: Icon(
                          obscureNew
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                      ),
                    ),
                    validator: (value) => value == null || value.length < 8
                        ? 'Minimum 8 caractères.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('reset-confirm-password-field'),
                    controller: confirmController,
                    obscureText: obscureNew,
                    decoration: const InputDecoration(
                      labelText: 'Confirmer le mot de passe *',
                    ),
                    validator: (value) => value != newPasswordController.text
                        ? 'Les mots de passe ne correspondent pas.'
                        : null,
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      dialogError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const ValueKey('confirm-local-reset-button'),
              onPressed: saving
                  ? null
                  : () async {
                      if (!dialogFormKey.currentState!.validate()) return;
                      setDialogState(() {
                        saving = true;
                        dialogError = null;
                      });
                      try {
                        await widget.authService.resetLocalPassword(
                          studentId: profile.studentId,
                          identityConfirmation: identityController.text,
                          newPassword: newPasswordController.text,
                        );
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop(true);
                        }
                      } on AuthException catch (error) {
                        setDialogState(() {
                          saving = false;
                          dialogError = error.message;
                        });
                      } catch (_) {
                        setDialogState(() {
                          saving = false;
                          dialogError = 'Réinitialisation impossible.';
                        });
                      }
                    },
              child: saving
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Réinitialiser'),
            ),
          ],
        ),
      ),
    );

    identityController.dispose();
    newPasswordController.dispose();
    confirmController.dispose();

    if (resetDone == true && mounted) {
      _passwordController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Mot de passe mis à jour pour ${profile.fullName}.'),
          ),
        );
    }
  }

  Future<void> _openHomeShowcase() async {
    final chosenId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => HomePage(
          isDark: widget.isDark,
          onToggleTheme: widget.onToggleTheme,
          onSelectStudent: (studentId) => Navigator.of(context).pop(studentId),
        ),
      ),
    );
    if (chosenId != null && mounted) {
      _selectStudent(chosenId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedProfile;
    final accent = context.studentAccent(selected.studentId);

    return Scaffold(
      body: Stack(
        children: [
          StudioAmbientBackground(accent: accent),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 40,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CreativeStudioBrand(
                              subtitle: 'PORTFOLIO BINÔME • IIT SFAX',
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: const ValueKey('login-home-button'),
                                    tooltip: 'Présentation MyPortfolio',
                                    onPressed: _openHomeShowcase,
                                    icon: const Icon(Icons.home_outlined),
                                  ),
                                  if (widget.onToggleTheme != null)
                                    ThemeModeButton(
                                      isDark: widget.isDark,
                                      onPressed: widget.onToggleTheme!,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Choisissez votre espace',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sélectionnez votre profil et saisissez votre mot de passe personnel.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: context.palette.textSecondary,
                                  ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                for (var i = 0; i < _profiles.length; i++) ...[
                                  Expanded(
                                    child: _StudentSelectorCard(
                                      key: ValueKey(
                                        'login-select-${_profiles[i].studentId}',
                                      ),
                                      profile: _profiles[i],
                                      selected:
                                          _profiles[i].studentId ==
                                          _selectedStudentId,
                                      onTap: () => _selectStudent(
                                        _profiles[i].studentId,
                                      ),
                                    ),
                                  ),
                                  if (i < _profiles.length - 1)
                                    const SizedBox(width: 12),
                                ],
                              ],
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: context.palette.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.08),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      StudentAvatar(
                                        profile: selected,
                                        size: 48,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              selected.fullName ??
                                                  selected.studentId,
                                              key: const ValueKey(
                                                'login-selected-name',
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            Text(
                                              'Accès privé au portfolio',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: accent,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  TextFormField(
                                    key: const ValueKey('login-password-field'),
                                    controller: _passwordController,
                                    obscureText: _obscured,
                                    onFieldSubmitted: (_) => _login(),
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: 'Mot de passe personnel',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                      ),
                                      suffixIcon: IconButton(
                                        key: const ValueKey(
                                          'toggle-password-visibility',
                                        ),
                                        tooltip: _obscured
                                            ? 'Afficher le mot de passe'
                                            : 'Masquer le mot de passe',
                                        onPressed: () => setState(
                                          () => _obscured = !_obscured,
                                        ),
                                        icon: Icon(
                                          _obscured
                                              ? Icons.visibility_rounded
                                              : Icons.visibility_off_rounded,
                                        ),
                                      ),
                                    ),
                                    validator: (value) =>
                                        value == null || value.isEmpty
                                        ? 'Saisissez votre mot de passe.'
                                        : null,
                                  ),
                                  if (_error != null)
                                    Container(
                                      margin: const EdgeInsets.only(top: 14),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error
                                            .withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .error
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.error_outline_rounded,
                                            size: 18,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _error!,
                                              key: const ValueKey(
                                                'login-error',
                                              ),
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  const SizedBox(height: 18),
                                  FilledButton.icon(
                                    key: const ValueKey('login-button'),
                                    onPressed: _busy ? null : _login,
                                    icon: _busy
                                        ? const SizedBox.square(
                                            dimension: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.arrow_forward_rounded,
                                          ),
                                    label: const Text('Se connecter'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: accent,
                                      foregroundColor: AppColors.lightSurface,
                                      minimumSize: const Size.fromHeight(52),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      key: const ValueKey(
                                        'forgot-password-button',
                                      ),
                                      onPressed: _busy
                                          ? null
                                          : _openLocalResetDialog,
                                      child: const Text(
                                        'Mot de passe oublié ?',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              key: const ValueKey('discover-portfolios-button'),
                              onPressed: _openHomeShowcase,
                              icon: const Icon(Icons.explore_outlined),
                              label: const Text(
                                'Découvrir les profils sur l’accueil',
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentSelectorCard extends StatelessWidget {
  const _StudentSelectorCard({
    required this.profile,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final StudentProfile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(profile.studentId);
    final nameParts = (profile.fullName ?? profile.studentId).split(' ');
    final firstName = nameParts.first;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    return Semantics(
      button: true,
      selected: selected,
      label: 'Sélectionner ${profile.fullName ?? profile.studentId}',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.12)
                  : context.palette.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? accent : context.palette.border,
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    StudentAvatar(
                      profile: profile,
                      size: 66,
                      ringColor: selected ? accent : context.palette.border,
                      showShadow: selected,
                    ),
                    if (selected)
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.palette.surface,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: AppColors.lightSurface,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 11),
                Text(
                  firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: selected ? accent : context.palette.textPrimary,
                  ),
                ),
                if (lastName.isNotEmpty)
                  Text(
                    lastName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.palette.textSecondary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
