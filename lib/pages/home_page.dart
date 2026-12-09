import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../models/student_profile.dart';
import '../services/local_storage_service.dart';
import '../theme/app_colors.dart';
import '../widgets/creative_studio_brand.dart';
import '../widgets/student_avatar.dart';
import '../widgets/theme_mode_button.dart';
import 'portfolio_page.dart';

/// Page d'accueil de MyPortfolio présentant le projet en binôme et les deux étudiants.
class HomePage extends StatefulWidget {
  const HomePage({
    this.activeStudentId,
    this.onSelectStudent,
    this.isDark = false,
    this.onToggleTheme,
    super.key,
  });

  final String? activeStudentId;
  final ValueChanged<String>? onSelectStudent;
  final bool isDark;
  final VoidCallback? onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  static const _storage = LocalStorageService();

  late final AnimationController _entranceController;
  List<StudentProfile> _profiles = StudentData.profiles;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final loaded = <StudentProfile>[];
    for (final profile in StudentData.profiles) {
      loaded.add(await _storage.getProfile(profile.studentId) ?? profile);
    }
    if (mounted) {
      setState(() => _profiles = loaded);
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

  Widget _animatedEntry(int index, Widget child) {
    final animation = _entrance(index);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  void _handleProfileTap(StudentProfile profile) {
    // Son propre portfolio : on revient simplement à l'espace connecté.
    if (profile.studentId == widget.activeStudentId &&
        widget.onSelectStudent != null) {
      widget.onSelectStudent!(profile.studentId);
      return;
    }

    // Sinon : consultation du portfolio en lecture seule (sans modification).
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PortfolioPage(
          profile: profile,
          isDark: widget.isDark,
          onToggleTheme: widget.onToggleTheme,
          onLoginRequest: widget.onSelectStudent == null
              ? null
              : () {
                  Navigator.of(context).pop(); // ferme la consultation
                  widget.onSelectStudent!(profile.studentId);
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: Stack(
        children: [
          const StudioAmbientBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth >= 700
                    ? 40.0
                    : 20.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    20,
                    horizontalPadding,
                    32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _animatedEntry(
                            0,
                            Row(
                              children: [
                                if (canPop) ...[
                                  IconButton.filledTonal(
                                    key: const ValueKey('home-back-button'),
                                    tooltip: 'Retour',
                                    onPressed: () =>
                                        Navigator.of(context).maybePop(),
                                    icon: const Icon(Icons.arrow_back_rounded),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: CreativeStudioBrand(
                                    subtitle: 'MON PORTFOLIO ÉTUDIANT',
                                    trailing: widget.onToggleTheme == null
                                        ? null
                                        : ThemeModeButton(
                                            isDark: widget.isDark,
                                            onPressed: widget.onToggleTheme!,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                          _animatedEntry(1, const _HeroBanner()),
                          const SizedBox(height: 26),
                          _animatedEntry(
                            2,
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Les deux portfolios',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.palette.gold.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '02 ÉTUDIANTS',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: context.palette.gold,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          for (
                            var index = 0;
                            index < _profiles.length;
                            index++
                          ) ...[
                            _animatedEntry(
                              index + 3,
                              _StudentShowcaseCard(
                                profile: _profiles[index],
                                isActiveSession:
                                    widget.activeStudentId ==
                                    _profiles[index].studentId,
                                onTap: () =>
                                    _handleProfileTap(_profiles[index]),
                              ),
                            ),
                            if (index < _profiles.length - 1)
                              const SizedBox(height: 16),
                          ],
                          const SizedBox(height: 26),
                          _animatedEntry(
                            5,
                            Center(
                              child: Text(
                                'Espaces personnels indépendants · IIT Sfax',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: context.palette.textSecondary,
                                    ),
                              ),
                            ),
                          ),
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

class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.palette.navy,
            context.palette.navy.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: context.palette.gold.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: context.palette.navy.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: Text(
              'CREATIVE STUDIO • BINÔME GLSI',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.goldLight,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              style: textTheme.headlineMedium?.copyWith(
                color: AppColors.darkText,
                fontWeight: FontWeight.w800,
                height: 1.12,
                letterSpacing: -0.6,
              ),
              children: const [
                TextSpan(text: 'Deux parcours,\nune même '),
                TextSpan(
                  text: 'exigence.',
                  style: TextStyle(color: AppColors.goldLight),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Consultez librement les deux portfolios, puis connectez-vous à votre espace personnel pour gérer votre profil, vos compétences et vos projets.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.darkSecondaryText,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentShowcaseCard extends StatelessWidget {
  const _StudentShowcaseCard({
    required this.profile,
    required this.isActiveSession,
    required this.onTap,
  });

  final StudentProfile profile;
  final bool isActiveSession;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(profile.studentId);
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        key: ValueKey('profile-card-${profile.studentId}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.palette.surface,
                context.palette.card,
                accent.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isActiveSession ? accent : accent.withValues(alpha: 0.28),
              width: isActiveSession ? 1.8 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StudentAvatar(profile: profile, size: 68),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                profile.fullName ?? profile.studentId,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (isActiveSession)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'ACTIF',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profile.institution ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: context.palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (profile.academicYear != null)
                              _MiniTag(
                                icon: Icons.calendar_today_rounded,
                                label: profile.academicYear!,
                                color: context.palette.gold,
                              ),
                            _MiniTag(
                              icon: Icons.auto_awesome_mosaic_rounded,
                              label: '${profile.skills.length} compétences',
                              color: accent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (profile.studyProgram != null) ...[
                const SizedBox(height: 14),
                Text(
                  profile.studyProgram!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    isActiveSession
                        ? 'REVENIR À MON PORTFOLIO'
                        : 'CONSULTER CE PORTFOLIO',
                    style: textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
