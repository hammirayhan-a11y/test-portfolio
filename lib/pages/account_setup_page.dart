import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../models/student_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/creative_studio_brand.dart';
import '../widgets/student_avatar.dart';
import '../widgets/theme_mode_button.dart';

class AccountSetupPage extends StatefulWidget {
  const AccountSetupPage({
    required this.authService,
    required this.onComplete,
    this.isDark = false,
    this.onToggleTheme,
    super.key,
  });

  final AuthService authService;
  final VoidCallback onComplete;
  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<AccountSetupPage> createState() => _AccountSetupPageState();
}

class _AccountSetupPageState extends State<AccountSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  final _obscured = <String, bool>{};
  List<StudentProfile> _missing = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMissing();
  }

  Future<void> _loadMissing() async {
    final ids = await widget.authService.configuredStudentIds();
    final missing = StudentData.profiles
        .where((profile) => !ids.contains(profile.studentId))
        .toList();
    for (final profile in missing) {
      for (final field in ['username', 'password', 'confirm']) {
        final key = '${profile.studentId}_$field';
        _controllers.putIfAbsent(key, TextEditingController.new);
        _obscured.putIfAbsent(key, () => true);
      }
    }
    if (mounted) {
      setState(() {
        _missing = missing;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    final names = _missing
        .map(
          (profile) => _controllers['${profile.studentId}_username']!.text
              .trim()
              .toLowerCase(),
        )
        .toList();
    if (names.toSet().length != names.length) {
      setState(
        () => _error = 'Chaque étudiant doit choisir un identifiant différent.',
      );
      return;
    }

    final passwords = _missing
        .map((profile) => _controllers['${profile.studentId}_password']!.text)
        .toList();
    if (passwords.toSet().length != passwords.length) {
      setState(
        () => _error = 'Les deux comptes doivent avoir des mots de passe strictement différents.',
      );
      return;
    }

    for (final profile in _missing) {
      final enteredUsername = _controllers['${profile.studentId}_username']!
          .text
          .trim();
      final owner = await widget.authService.studentIdForUsername(
        enteredUsername,
      );
      if (owner != null && owner != profile.studentId) {
        if (!mounted) return;
        setState(() => _error = 'Cet identifiant est déjà utilisé.');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      for (final profile in _missing) {
        await widget.authService.createAccount(
          studentId: profile.studentId,
          username: _controllers['${profile.studentId}_username']!.text,
          password: _controllers['${profile.studentId}_password']!.text,
        );
      }
      widget.onComplete();
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'La création des comptes a échoué. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String studentId,
    String name,
    String label, {
    String? hint,
    bool password = false,
    String? Function(String?)? validator,
  }) {
    final key = '${studentId}_$name';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextFormField(
        key: ValueKey('setup-$key'),
        controller: _controllers[key],
        obscureText: password && (_obscured[key] ?? true),
        textInputAction: TextInputAction.next,
        autofillHints: password
            ? const [AutofillHints.newPassword]
            : const [AutofillHints.username],
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(
            password
                ? Icons.lock_outline_rounded
                : Icons.person_outline_rounded,
          ),
          suffixIcon: password
              ? IconButton(
                  tooltip: (_obscured[key] ?? true) ? 'Afficher' : 'Masquer',
                  onPressed: () => setState(
                    () => _obscured[key] = !(_obscured[key] ?? true),
                  ),
                  icon: Icon(
                    (_obscured[key] ?? true)
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                )
              : null,
        ),
        validator:
            validator ??
            (value) => (value == null || value.trim().isEmpty)
                ? 'Ce champ est obligatoire.'
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_missing.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onComplete());
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: Stack(
        children: [
          const StudioAmbientBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CreativeStudioBrand(
                            subtitle: 'CONFIGURATION INITIALE',
                            trailing: widget.onToggleTheme == null
                                ? null
                                : ThemeModeButton(
                                    isDark: widget.isDark,
                                    onPressed: widget.onToggleTheme!,
                                  ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: context.palette.card,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: context.palette.gold.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Initialisez vos espaces personnels',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Chaque étudiant définit son propre identifiant et un mot de passe personnel distinct (8 caractères minimum).',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: context.palette.textSecondary,
                                        height: 1.45,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          for (final profile in _missing) ...[
                            _SetupStudentCard(
                              profile: profile,
                              children: [
                                _field(
                                  profile.studentId,
                                  'username',
                                  'Identifiant personnel *',
                                  hint: 'Ex. ${profile.studentId}_iit',
                                ),
                                _field(
                                  profile.studentId,
                                  'password',
                                  'Mot de passe personnel (8 car. min.) *',
                                  password: true,
                                  validator: (value) =>
                                      (value == null || value.length < 8)
                                      ? 'Utilisez au moins 8 caractères.'
                                      : null,
                                ),
                                _field(
                                  profile.studentId,
                                  'confirm',
                                  'Confirmer le mot de passe *',
                                  password: true,
                                  validator: (value) =>
                                      value !=
                                          _controllers['${profile.studentId}_password']!
                                              .text
                                      ? 'Les mots de passe ne correspondent pas.'
                                      : null,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_error != null) _ErrorMessage(_error!),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            key: const ValueKey('create-accounts-button'),
                            onPressed: _saving ? null : _save,
                            icon: _saving
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.verified_user_outlined),
                            label: const Text('Enregistrer les deux comptes'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Stockage local sécurisé par empreinte salée (PBKDF2) via SharedPreferencesAsync. Les deux portfolios restent totalement indépendants.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.palette.textSecondary,
                                  height: 1.4,
                                ),
                          ),
                          SizedBox(
                            height: constraints.maxHeight > 600 ? 18 : 6,
                          ),
                        ],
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

class _SetupStudentCard extends StatelessWidget {
  const _SetupStudentCard({required this.profile, required this.children});

  final StudentProfile profile;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(profile.studentId);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StudentAvatar(profile: profile, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName ?? profile.studentId,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      profile.studyProgram ?? 'Portfolio étudiant',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.error.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.35),
      ),
    ),
    child: Row(
      children: [
        Icon(
          Icons.error_outline_rounded,
          color: Theme.of(context).colorScheme.error,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            key: const ValueKey('auth-error'),
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
