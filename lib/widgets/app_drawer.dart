import 'package:flutter/material.dart';

import '../models/student_profile.dart';
import '../theme/app_colors.dart';
import 'student_avatar.dart';

/// Menu latéral du portfolio connecté (Atelier 6 : Drawer + Navigator).
///
/// Chaque entrée ferme d'abord le Drawer avec `Navigator.pop(context)`
/// puis appelle le callback fourni par la page parente.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    required this.profile,
    required this.onOpenProjects,
    required this.onOpenGithub,
    required this.onOpenBinome,
    required this.onOpenSettings,
    required this.onLogout,
    super.key,
  });

  final StudentProfile profile;
  final VoidCallback onOpenProjects;
  final VoidCallback onOpenGithub;
  final VoidCallback onOpenBinome;
  final VoidCallback onOpenSettings;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(profile.studentId);

    return Drawer(
      key: const ValueKey('app-drawer'),
      backgroundColor: context.palette.surface,
      child: Column(
        children: [
          _DrawerHeader(profile: profile, accent: accent),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerItem(
                  icon: Icons.person_rounded,
                  label: 'Mon portfolio',
                  accent: accent,
                  onTap: () => Navigator.pop(context),
                ),
                _DrawerItem(
                  itemKey: const ValueKey('drawer-projects'),
                  icon: Icons.work_rounded,
                  label: 'Mes projets',
                  accent: accent,
                  onTap: () => _closeThen(context, onOpenProjects),
                ),
                _DrawerItem(
                  itemKey: const ValueKey('drawer-github'),
                  icon: Icons.code_rounded,
                  label: 'Dépôts GitHub',
                  accent: accent,
                  onTap: () => _closeThen(context, onOpenGithub),
                ),
                _DrawerItem(
                  itemKey: const ValueKey('drawer-binome'),
                  icon: Icons.groups_rounded,
                  label: 'Le binôme',
                  accent: accent,
                  onTap: () => _closeThen(context, onOpenBinome),
                ),
                const Divider(indent: 20, endIndent: 20),
                _DrawerItem(
                  itemKey: const ValueKey('drawer-settings'),
                  icon: Icons.settings_rounded,
                  label: 'Paramètres',
                  accent: accent,
                  onTap: () => _closeThen(context, onOpenSettings),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _DrawerItem(
            itemKey: const ValueKey('drawer-logout'),
            icon: Icons.logout_rounded,
            label: 'Se déconnecter',
            accent: Theme.of(context).colorScheme.error,
            onTap: () => _closeThen(context, onLogout),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _closeThen(BuildContext context, VoidCallback action) {
    Navigator.pop(context);
    action();
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.profile, required this.accent});

  final StudentProfile profile;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 24,
        20,
        22,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, Color.lerp(AppColors.navy, accent, 0.35)!],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentAvatar(profile: profile, size: 72, ringColor: accent),
          const SizedBox(height: 14),
          Text(
            profile.fullName ?? profile.studentId,
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.darkText,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            profile.institution ?? 'MyPortfolio',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.darkSecondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.itemKey,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final Key? itemKey;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: itemKey,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: accent, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      onTap: onTap,
    );
  }
}
