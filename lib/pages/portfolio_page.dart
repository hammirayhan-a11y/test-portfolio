import 'package:flutter/material.dart';

import '../models/github_repository.dart';
import '../models/student_profile.dart';
import '../services/auth_service.dart';
import '../services/github_service.dart';
import '../services/local_storage_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_drawer.dart';
import '../widgets/creative_studio_brand.dart';
import '../widgets/portfolio_sections.dart';
import '../widgets/student_avatar.dart';
import '../widgets/theme_mode_button.dart';
import 'github_repositories_page.dart';
import 'home_page.dart';
import 'profile_edit_page.dart';
import 'projects_page.dart';
import 'settings_page.dart';

class PortfolioPage extends StatefulWidget {
  const PortfolioPage({
    required this.profile,
    this.authService = const AuthService(),
    this.onLogout,
    this.onSwitchStudent,
    this.onProfileUpdated,
    this.isDark = false,
    this.onToggleTheme,
    this.onThemeChanged,
    this.onLoginRequest,
    super.key,
  });

  final StudentProfile profile;
  final AuthService authService;
  final VoidCallback? onLogout;
  final ValueChanged<String>? onSwitchStudent;
  final ValueChanged<StudentProfile>? onProfileUpdated;
  final bool isDark;
  final VoidCallback? onToggleTheme;

  /// Callback de MyApp (Atelier 9) pour la page Paramètres.
  final ValueChanged<bool>? onThemeChanged;

  /// En consultation (lecture seule), permet de se connecter à cet espace.
  final VoidCallback? onLoginRequest;

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage>
    with SingleTickerProviderStateMixin {
  static const _storage = LocalStorageService();

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final AnimationController _entranceController;
  late StudentProfile _profile;

  /// Seul l'étudiant connecté peut modifier son portfolio ;
  /// sinon la page est affichée en lecture seule.
  bool get _isOwner => widget.onLogout != null;
  int _projectsCount = 0;

  /// Dépôts GitHub pour le résumé (FutureBuilder), chargés une seule fois.
  Future<List<GithubRepository>>? _githubRepos;

  void _loadGithubSummary() {
    final username = _profile.githubUsername?.trim() ?? '';
    if (username.isEmpty) {
      _githubRepos = null;
      return;
    }
    final service = GithubService();
    _githubRepos = service
        .getRepositories(username)
        .whenComplete(service.close);
  }

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _loadProjectsCount();
    _loadGithubSummary();
  }

  @override
  void didUpdateWidget(covariant PortfolioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.studentId != widget.profile.studentId ||
        oldWidget.profile != widget.profile) {
      final githubChanged =
          oldWidget.profile.githubUsername != widget.profile.githubUsername;
      _profile = widget.profile;
      _loadProjectsCount();
      if (githubChanged) _loadGithubSummary();
    }
  }

  Future<void> _loadProjectsCount() async {
    try {
      final projects = await _storage.getProjects(_profile.studentId);
      if (mounted) {
        setState(() => _projectsCount = projects.length);
      }
    } catch (_) {
      // Ne bloque pas l'affichage du portfolio si la lecture du compteur échoue.
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Animation<double> _entrance(int index) {
    final start = index * 0.12;
    final end = (start + 0.52).clamp(0.0, 1.0);
    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Widget _animatedSection(int index, Widget child) {
    final animation = _entrance(index);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push<StudentProfile>(
      MaterialPageRoute(builder: (_) => ProfileEditPage(profile: _profile)),
    );
    if (updated == null || !mounted) return;
    try {
      await _storage.saveProfile(updated);
      if (!mounted) return;
      final githubChanged = updated.githubUsername != _profile.githubUsername;
      setState(() {
        _profile = updated;
        if (githubChanged) _loadGithubSummary();
      });
      widget.onProfileUpdated?.call(updated);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Profil mis à jour et enregistré.')),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : $error')),
        );
    }
  }

  Future<void> _openChangePasswordDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var obscure = true;
    var saving = false;
    String? dialogError;

    final changed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: context.palette.surface,
          title: const Text('Modifier mon mot de passe'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Compte de ${_profile.fullName ?? _profile.studentId}. Votre mot de passe doit rester différent de celui de l’autre étudiant.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.palette.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('change-current-password'),
                    controller: currentController,
                    obscureText: obscure,
                    decoration: const InputDecoration(
                      labelText: 'Mot de passe actuel *',
                    ),
                    validator: (v) => v == null || v.isEmpty
                        ? 'Saisissez votre mot de passe actuel.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('change-new-password'),
                    controller: newController,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Nouveau mot de passe (8 car. min.) *',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setDialogState(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                      ),
                    ),
                    validator: (v) => v == null || v.length < 8
                        ? 'Minimum 8 caractères.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('change-confirm-password'),
                    controller: confirmController,
                    obscureText: obscure,
                    decoration: const InputDecoration(
                      labelText: 'Confirmer le nouveau mot de passe *',
                    ),
                    validator: (v) => v != newController.text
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
              key: const ValueKey('confirm-change-password'),
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        saving = true;
                        dialogError = null;
                      });
                      try {
                        await widget.authService.changePassword(
                          studentId: _profile.studentId,
                          currentPassword: currentController.text,
                          newPassword: newController.text,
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
                          dialogError =
                              'Impossible de modifier le mot de passe.';
                        });
                      }
                    },
              child: saving
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    currentController.dispose();
    newController.dispose();
    confirmController.dispose();

    if (changed == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Mot de passe modifié avec succès.')),
        );
    }
  }

  Future<void> _openBinomeHome() async {
    final chosenId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => HomePage(
          activeStudentId: _profile.studentId,
          isDark: widget.isDark,
          onToggleTheme: widget.onToggleTheme,
          onSelectStudent: (studentId) => Navigator.of(context).pop(studentId),
        ),
      ),
    );

    if (chosenId == null || !mounted) return;
    if (chosenId == _profile.studentId) return;

    if (widget.onSwitchStudent != null) {
      widget.onSwitchStudent!(chosenId);
    } else if (widget.onLogout != null) {
      widget.onLogout!();
    }
  }

  Future<void> _openProjects() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ProjectsPage(profile: _profile, readOnly: !_isOwner),
      ),
    );
    await _loadProjectsCount();
  }

  void _openSettings() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          profile: _profile,
          darkMode: widget.isDark,
          onThemeChanged: widget.onThemeChanged ?? (_) {},
          onEditProfile: _openEditProfile,
          onChangePassword: _openChangePasswordDialog,
          onLogout: widget.onLogout,
          onResetData: _isOwner ? _confirmAndResetData : null,
        ),
      ),
    );
  }

  /// Après confirmation, efface les données enregistrées de l'étudiant
  /// connecté : son profil et ses projets reviennent aux données de départ.
  Future<void> _confirmAndResetData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.restart_alt_rounded),
        title: const Text('Réinitialiser mes données ?'),
        content: const Text(
          'Votre profil et vos projets reviendront aux informations de '
          'départ. Les modifications et les projets ajoutés seront perdus. '
          'Le portfolio de l’autre étudiant n’est pas touché.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const ValueKey('confirm-reset-data'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _storage.resetStudentData(_profile.studentId);
      final restored = await _storage.getProfile(_profile.studentId);
      if (!mounted || restored == null) return;
      setState(() {
        _profile = restored;
        _loadGithubSummary();
      });
      widget.onProfileUpdated?.call(restored);
      await _loadProjectsCount();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Données réinitialisées.')),
        );
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Réinitialisation impossible : $error')),
        );
    }
  }

  void _openGithub() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GithubRepositoriesPage(profile: _profile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(_profile.studentId);
    final skills = _groupSkills(_profile.skills);
    final academicDetails = <_ProfileDetail>[
      if (_hasText(_profile.studyProgram))
        _ProfileDetail(
          label: 'Formation et spécialité',
          value: _profile.studyProgram!.trim(),
          icon: Icons.school_rounded,
        ),
      if (_hasText(_profile.institution))
        _ProfileDetail(
          label: 'Établissement',
          value: _profile.institution!.trim(),
          icon: Icons.account_balance_rounded,
        ),
      if (_hasText(_profile.academicYear))
        _ProfileDetail(
          label: 'Période',
          value: _profile.academicYear!.trim(),
          icon: Icons.calendar_month_rounded,
        ),
      if (_hasText(_profile.location) &&
          !_containsIgnoreCase(_profile.institution, _profile.location!))
        _ProfileDetail(
          label: 'Localisation',
          value: _profile.location!.trim(),
          icon: Icons.location_on_rounded,
        ),
    ];
    final contactDetails = <_ProfileDetail>[
      if (_hasText(_profile.email))
        _ProfileDetail(
          label: 'E-mail',
          value: _profile.email!.trim(),
          icon: Icons.alternate_email_rounded,
        ),
      if (_hasText(_profile.phone))
        _ProfileDetail(
          label: 'Téléphone',
          value: _profile.phone!.trim(),
          icon: Icons.phone_rounded,
        ),
      if (_hasText(_profile.githubUsername))
        _ProfileDetail(
          label: 'GitHub',
          value: '@${_profile.githubUsername!.trim()}',
          icon: Icons.code_rounded,
        ),
      if (_hasText(_profile.linkedinUrl))
        _ProfileDetail(
          label: 'LinkedIn',
          value: _profile.linkedinUrl!.trim(),
          icon: Icons.business_center_rounded,
        ),
    ];
    final timeline = [..._profile.experiences, ..._profile.education];
    final extras = <String, List<String>>{
      'Langues': _profile.languages,
      'Certifications': _profile.certifications,
      'Clubs et hackathons': _profile.activities,
      'Qualités': _profile.softSkills,
      'Centres d’intérêt': _profile.interests,
    };
    final hasExtras = extras.values.any((items) => items.isNotEmpty);

    return Scaffold(
      key: _scaffoldKey,
      drawer: _isOwner
          ? AppDrawer(
              profile: _profile,
              onOpenProjects: _openProjects,
              onOpenGithub: _openGithub,
              onOpenBinome: _openBinomeHome,
              onOpenSettings: _openSettings,
              onLogout: widget.onLogout!,
            )
          : null,
      body: Stack(
        children: [
          StudioAmbientBackground(accent: accent),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth >= 760
                    ? 40.0
                    : 20.0;
                final canPop = Navigator.of(context).canPop();
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    36,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _animatedSection(
                            0,
                            _PageHeader(
                              accent: accent,
                              canPop: canPop,
                              onOpenMenu: _isOwner
                                  ? () =>
                                        _scaffoldKey.currentState?.openDrawer()
                                  : null,
                              onOpenHome: _isOwner ? _openBinomeHome : null,
                              onOpenSettings: _isOwner ? _openSettings : null,
                              onEditProfile: widget.onLogout != null
                                  ? _openEditProfile
                                  : null,
                              onChangePassword: widget.onLogout != null
                                  ? _openChangePasswordDialog
                                  : null,
                              onLogout: widget.onLogout,
                              isDark: widget.isDark,
                              onToggleTheme: widget.onToggleTheme,
                            ),
                          ),
                          if (!_isOwner) ...[
                            const SizedBox(height: 14),
                            _ReadOnlyBanner(
                              profile: _profile,
                              accent: accent,
                              onLoginRequest: widget.onLoginRequest,
                            ),
                          ],
                          const SizedBox(height: 18),
                          _animatedSection(
                            1,
                            _ProfileHero(
                              profile: _profile,
                              accent: accent,
                              projectsCount: _projectsCount,
                              skillsCount: _profile.skills.length,
                              onEditProfile: widget.onLogout != null
                                  ? _openEditProfile
                                  : null,
                            ),
                          ),
                          if (_hasText(_profile.biography)) ...[
                            const SizedBox(height: 22),
                            _animatedSection(
                              2,
                              _AboutSection(
                                biography: _profile.biography!.trim(),
                                accent: accent,
                              ),
                            ),
                          ],
                          if (academicDetails.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _animatedSection(
                              3,
                              _ContentSection(
                                title: 'Parcours académique',
                                subtitle: 'Formation et établissement',
                                icon: Icons.school_outlined,
                                accent: accent,
                                child: _DetailsPanel(
                                  details: academicDetails,
                                  accent: accent,
                                ),
                              ),
                            ),
                          ],
                          if (skills.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _animatedSection(
                              4,
                              _SkillsSection(
                                groupedSkills: skills,
                                accent: accent,
                              ),
                            ),
                          ],
                          if (_profile.skillLevels.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _ContentSection(
                              title: 'Compétences phares',
                              subtitle: 'Mon niveau sur les technologies clés',
                              icon: Icons.bar_chart_rounded,
                              accent: accent,
                              child: _Panel(
                                accent: accent,
                                child: SkillLevelsList(
                                  levels: _profile.skillLevels,
                                  accent: accent,
                                ),
                              ),
                            ),
                          ],
                          if (timeline.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _ContentSection(
                              title: 'Expériences et formation',
                              subtitle: 'Stages, diplômes et parcours',
                              icon: Icons.timeline_rounded,
                              accent: accent,
                              child: _Panel(
                                accent: accent,
                                child: TimelineList(
                                  entries: timeline,
                                  accent: accent,
                                ),
                              ),
                            ),
                          ],
                          if (hasExtras) ...[
                            const SizedBox(height: 26),
                            _ContentSection(
                              title: 'Au-delà du code',
                              subtitle: 'Langues, certifications, activités et passions',
                              icon: Icons.emoji_events_outlined,
                              accent: accent,
                              child: _Panel(
                                accent: accent,
                                child: ChipGroups(
                                  groups: extras,
                                  accent: accent,
                                ),
                              ),
                            ),
                          ],
                          if (_githubRepos != null) ...[
                            const SizedBox(height: 26),
                            _ContentSection(
                              title: 'Activité GitHub',
                              subtitle: 'Résumé calculé avec l’API REST GitHub',
                              icon: Icons.code_rounded,
                              accent: accent,
                              child: _Panel(
                                accent: accent,
                                child: GithubSummary(
                                  repositories: _githubRepos!,
                                  accent: accent,
                                  onOpen: _openGithub,
                                ),
                              ),
                            ),
                          ],
                          if (contactDetails.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _animatedSection(
                              5,
                              _ContentSection(
                                title: 'Coordonnées',
                                subtitle: 'Informations de contact',
                                icon: Icons.contact_page_outlined,
                                accent: accent,
                                child: _DetailsPanel(
                                  details: contactDetails,
                                  accent: accent,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          _animatedSection(
                            5,
                            _SpacesSection(
                              profile: _profile,
                              projectsCount: _projectsCount,
                              accent: accent,
                              onOpenProjects: _openProjects,
                              onOpenGithub: _openGithub,
                            ),
                          ),
                          const SizedBox(height: 28),
                          _animatedSection(6, const _PageFooter()),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner({
    required this.profile,
    required this.accent,
    this.onLoginRequest,
  });

  final StudentProfile profile;
  final Color accent;
  final VoidCallback? onLoginRequest;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('read-only-banner'),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(Icons.visibility_rounded, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Consultation en lecture seule du portfolio de '
              '${profile.fullName ?? profile.studentId}.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.palette.textPrimary,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
          if (onLoginRequest != null) ...[
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              key: const ValueKey('read-only-login-button'),
              onPressed: onLoginRequest,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Se connecter'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.accent,
    required this.canPop,
    this.onOpenMenu,
    this.onOpenHome,
    this.onOpenSettings,
    this.onEditProfile,
    this.onChangePassword,
    this.onLogout,
    required this.isDark,
    this.onToggleTheme,
  });

  final Color accent;
  final bool canPop;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onOpenHome;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onEditProfile;
  final VoidCallback? onChangePassword;
  final VoidCallback? onLogout;
  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (canPop) ...[
              IconButton.filledTonal(
                key: const ValueKey('portfolio-back-button'),
                tooltip: 'Retour',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
              ),
              const SizedBox(width: 10),
            ] else if (onOpenMenu != null) ...[
              IconButton.filledTonal(
                key: const ValueKey('open-drawer-button'),
                tooltip: 'Menu',
                onPressed: onOpenMenu,
                icon: const Icon(Icons.menu_rounded, size: 20),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: CreativeStudioBrand(
                subtitle: 'MON PORTFOLIO',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onToggleTheme != null)
                      ThemeModeButton(
                        isDark: isDark,
                        onPressed: onToggleTheme!,
                      ),
                    if (onLogout != null)
                      IconButton(
                        key: const ValueKey('logout-button'),
                        tooltip: 'Se déconnecter',
                        onPressed: onLogout,
                        icon: const Icon(Icons.logout_rounded),
                        color: accent,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (onOpenHome != null)
              _HeaderActionChip(
                buttonKey: const ValueKey('portfolio-home-button'),
                icon: Icons.groups_2_outlined,
                label: 'Binôme',
                accent: context.palette.gold,
                onTap: onOpenHome!,
              ),
            if (onEditProfile != null)
              _HeaderActionChip(
                buttonKey: const ValueKey('edit-profile-button'),
                icon: Icons.edit_outlined,
                label: 'Modifier le profil',
                accent: accent,
                onTap: onEditProfile!,
              ),
            if (onChangePassword != null)
              _HeaderActionChip(
                buttonKey: const ValueKey('change-password-button'),
                icon: Icons.key_outlined,
                label: 'Mot de passe',
                accent: context.palette.textPrimary,
                onTap: onChangePassword!,
              ),
            if (onOpenSettings != null)
              _HeaderActionChip(
                buttonKey: const ValueKey('settings-button'),
                icon: Icons.settings_outlined,
                label: 'Paramètres',
                accent: context.palette.teal,
                onTap: onOpenSettings!,
              ),
          ],
        ),
      ],
    );
  }
}

class _HeaderActionChip extends StatelessWidget {
  const _HeaderActionChip({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      key: buttonKey,
      onPressed: onTap,
      avatar: Icon(icon, size: 17, color: accent),
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: context.palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      backgroundColor: context.palette.surface,
      side: BorderSide(color: context.palette.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.profile,
    required this.accent,
    required this.projectsCount,
    required this.skillsCount,
    this.onEditProfile,
  });

  final StudentProfile profile;
  final Color accent;
  final int projectsCount;
  final int skillsCount;
  final VoidCallback? onEditProfile;

  String get _displayName {
    if (_hasText(profile.fullName)) {
      return profile.fullName!.trim();
    }
    return 'Profil ${profile.studentId}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.palette.surface,
            context.palette.card,
            accent.withValues(alpha: 0.10),
          ],
          stops: const [0, 0.62, 1],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 500;
                final identity = _IdentityDetails(
                  profile: profile,
                  displayName: _displayName,
                  accent: accent,
                );
                final avatar = StudentAvatar(
                  profile: profile,
                  size: 108,
                  ringColor: accent,
                );

                if (isWide) {
                  return Row(
                    children: [
                      Expanded(child: identity),
                      const SizedBox(width: 24),
                      avatar,
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        avatar,
                        const Spacer(),
                        if (onEditProfile != null)
                          OutlinedButton.icon(
                            onPressed: onEditProfile,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Modifier'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: accent,
                              side: BorderSide(
                                color: accent.withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    identity,
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            Divider(color: context.palette.border, height: 1),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _StatPill(
                  icon: Icons.work_outline_rounded,
                  label:
                      '$projectsCount ${projectsCount == 1 ? 'projet' : 'projets'}',
                  color: accent,
                ),
                _StatPill(
                  icon: Icons.auto_awesome_mosaic_outlined,
                  label: '$skillsCount compétences',
                  color: context.palette.gold,
                ),
                if (_hasText(profile.location))
                  _StatPill(
                    icon: Icons.location_on_outlined,
                    label: profile.location!.trim(),
                    color: context.palette.teal,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 7),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityDetails extends StatelessWidget {
  const _IdentityDetails({
    required this.profile,
    required this.displayName,
    required this.accent,
  });

  final StudentProfile profile;
  final String displayName;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: accent.withValues(alpha: 0.28)),
          ),
          child: Text(
            '${profile.studentId == 'rayhan' ? 'ÉTUDIANTE' : 'ÉTUDIANT'} • ${profile.studentId.toUpperCase()}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          displayName,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: context.palette.textPrimary,
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -0.6,
          ),
        ),
        if (_hasText(profile.headline)) ...[
          const SizedBox(height: 8),
          Text(
            profile.headline!.trim(),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
        if (_hasText(profile.studyProgram)) ...[
          const SizedBox(height: 8),
          Text(
            profile.studyProgram!.trim(),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.textSecondary, height: 1.45),
          ),
        ],
        if (_hasText(profile.objective)) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.flag_rounded, size: 18, color: context.palette.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  profile.objective!.trim(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.biography, required this.accent});

  final String biography;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: accent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.format_quote_rounded, color: accent, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              biography,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: context.palette.textPrimary, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentSection extends StatelessWidget {
  const _ContentSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: title,
          subtitle: subtitle,
          icon: icon,
          accent: accent,
        ),
        const SizedBox(height: 14),
        child,
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.24)),
          ),
          child: Icon(icon, color: accent, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.palette.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileDetail {
  const _ProfileDetail({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;
}

class _DetailsPanel extends StatelessWidget {
  const _DetailsPanel({required this.details, required this.accent});

  final List<_ProfileDetail> details;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: accent,
      child: Column(
        children: [
          for (var index = 0; index < details.length; index++) ...[
            _DetailRow(detail: details[index], accent: accent),
            if (index < details.length - 1) ...[
              const SizedBox(height: 16),
              Divider(height: 1, color: context.palette.border),
              const SizedBox(height: 16),
            ],
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.detail, required this.accent});

  final _ProfileDetail detail;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(detail.icon, color: accent, size: 18),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                detail.label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.palette.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail.value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.palette.textPrimary,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SkillsSection extends StatelessWidget {
  const _SkillsSection({required this.groupedSkills, required this.accent});

  final Map<String, List<String>> groupedSkills;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final totalSkills = groupedSkills.values.fold<int>(
      0,
      (total, skills) => total + skills.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'Compétences',
          subtitle:
              '$totalSkills compétences · ${groupedSkills.length} catégories',
          icon: Icons.auto_awesome_mosaic_rounded,
          accent: accent,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 620;
            final cardWidth = isWide
                ? (constraints.maxWidth - 14) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final entry in groupedSkills.entries)
                  SizedBox(
                    width: cardWidth,
                    child: _SkillCategoryCard(
                      category: entry.key,
                      skills: entry.value,
                      accent: accent,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SkillCategoryCard extends StatelessWidget {
  const _SkillCategoryCard({
    required this.category,
    required this.skills,
    required this.accent,
  });

  final String category;
  final List<String> skills;
  final Color accent;

  IconData get _icon {
    switch (category.toLowerCase()) {
      case 'développement':
        return Icons.code_rounded;
      case 'langage':
        return Icons.terminal_rounded;
      case 'base de données':
        return Icons.storage_rounded;
      case 'technologie':
        return Icons.settings_suggest_rounded;
      case 'outil':
        return Icons.build_rounded;
      case 'domaine':
        return Icons.insights_rounded;
      case 'langue':
        return Icons.translate_rounded;
      default:
        return Icons.star_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Panel(
      accent: accent,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_icon, size: 18, color: accent),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  category,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${skills.length}',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: accent, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in skills)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.surface,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Text(
                    skill,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.palette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.accent,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Color accent;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.palette.card.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.palette.border),
      ),
      child: child,
    );
  }
}

class _SpacesSection extends StatelessWidget {
  const _SpacesSection({
    required this.profile,
    required this.projectsCount,
    required this.accent,
    required this.onOpenProjects,
    required this.onOpenGithub,
  });

  final StudentProfile profile;
  final int projectsCount;
  final Color accent;
  final VoidCallback onOpenProjects;
  final VoidCallback onOpenGithub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'Explorer',
          subtitle: 'Projets personnels et dépôts GitHub',
          icon: Icons.explore_outlined,
          accent: accent,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 620;
            final cardWidth = isWide
                ? (constraints.maxWidth - 14) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _SpaceCard(
                    key: const ValueKey('future-projects-card'),
                    title: 'Mes projets',
                    subtitle: '$projectsCount réalisation(s) enregistrée(s)',
                    icon: Icons.work_outline_rounded,
                    accent: accent,
                    onTap: onOpenProjects,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _SpaceCard(
                    key: const ValueKey('future-github-card'),
                    title: 'Mes dépôts GitHub',
                    subtitle: _hasText(profile.githubUsername)
                        ? '@${profile.githubUsername!.trim()}'
                        : 'Compte à renseigner',
                    icon: Icons.code_rounded,
                    accent: context.palette.gold,
                    onTap: onOpenGithub,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SpaceCard extends StatelessWidget {
  const _SpaceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: ValueKey('future-section-${title.toLowerCase()}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: context.palette.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios_rounded, size: 15, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageFooter extends StatelessWidget {
  const _PageFooter();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'MYPORTFOLIO • CREATIVE STUDIO',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.palette.textSecondary.withValues(alpha: 0.75),
          letterSpacing: 1.8,
        ),
      ),
    );
  }
}

Map<String, List<String>> _groupSkills(List<String> skills) {
  final groupedSkills = <String, List<String>>{};

  for (final skill in skills) {
    final cleanedSkill = skill.trim();
    if (cleanedSkill.isEmpty) {
      continue;
    }

    final separatorIndex = cleanedSkill.indexOf(':');
    final hasCategory =
        separatorIndex > 0 && separatorIndex < cleanedSkill.length - 1;
    final category = hasCategory
        ? cleanedSkill.substring(0, separatorIndex).trim()
        : 'Compétences';
    final name = hasCategory
        ? cleanedSkill.substring(separatorIndex + 1).trim()
        : cleanedSkill;

    if (name.isEmpty) {
      continue;
    }
    groupedSkills.putIfAbsent(category, () => []).add(name);
  }

  return groupedSkills;
}

bool _hasText(String? value) => value != null && value.trim().isNotEmpty;

bool _containsIgnoreCase(String? source, String value) {
  return source != null && source.toLowerCase().contains(value.toLowerCase());
}
