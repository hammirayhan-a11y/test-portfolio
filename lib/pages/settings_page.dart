import 'package:flutter/material.dart';

import '../models/student_profile.dart';
import '../theme/app_colors.dart';
import '../widgets/creative_studio_brand.dart';

/// Page Paramètres (Atelier 9).
///
/// Elle affiche les contrôles ; MyApp conserve la valeur du thème et la
/// reçoit par le callback [onThemeChanged]. Comme `darkMode` est une valeur
/// figée à l'ouverture, la page garde sa propre copie avec setState.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.profile,
    required this.darkMode,
    required this.onThemeChanged,
    this.onEditProfile,
    this.onChangePassword,
    this.onLogout,
    this.onResetData,
    super.key,
  });

  final StudentProfile profile;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback? onEditProfile;
  final VoidCallback? onChangePassword;
  final VoidCallback? onLogout;

  /// Réinitialise le profil et les projets de l'étudiant connecté.
  final VoidCallback? onResetData;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late bool _darkMode;

  @override
  void initState() {
    super.initState();
    _darkMode = widget.darkMode;
  }

  void _changeTheme(bool value) {
    setState(() => _darkMode = value);
    widget.onThemeChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(widget.profile.studentId);

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: Stack(
        children: [
          StudioAmbientBackground(accent: accent),
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              _SettingsSection(
                title: 'Apparence',
                children: [
                  SwitchListTile(
                    key: const ValueKey('settings-dark-mode'),
                    secondary: _LeadingIcon(
                      icon: _darkMode
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: accent,
                    ),
                    title: const Text('Thème sombre'),
                    subtitle: Text(
                      _darkMode ? 'Activé' : 'Désactivé',
                      style: TextStyle(color: context.palette.textSecondary),
                    ),
                    activeThumbColor: accent,
                    value: _darkMode,
                    onChanged: _changeTheme,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SettingsSection(
                title: 'Mon compte',
                children: [
                  if (widget.onEditProfile != null)
                    _SettingsTile(
                      tileKey: const ValueKey('settings-edit-profile'),
                      icon: Icons.edit_rounded,
                      color: accent,
                      title: 'Modifier mon profil',
                      onTap: _popThen(widget.onEditProfile!),
                    ),
                  if (widget.onChangePassword != null)
                    _SettingsTile(
                      tileKey: const ValueKey('settings-change-password'),
                      icon: Icons.key_rounded,
                      color: accent,
                      title: 'Changer mon mot de passe',
                      onTap: _popThen(widget.onChangePassword!),
                    ),
                  if (widget.onResetData != null)
                    _SettingsTile(
                      tileKey: const ValueKey('settings-reset-data'),
                      icon: Icons.restart_alt_rounded,
                      color: Theme.of(context).colorScheme.error,
                      title: 'Réinitialiser mes données',
                      subtitle:
                          'Remet mon profil et mes projets comme au départ.',
                      onTap: _popThen(widget.onResetData!),
                    ),
                  if (widget.onLogout != null)
                    _SettingsTile(
                      tileKey: const ValueKey('settings-logout'),
                      icon: Icons.logout_rounded,
                      color: Theme.of(context).colorScheme.error,
                      title: 'Se déconnecter',
                      onTap: _popThen(widget.onLogout!),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _SettingsSection(
                title: 'À propos',
                children: [
                  _SettingsTile(
                    icon: Icons.info_outline_rounded,
                    color: context.palette.gold,
                    title: 'MyPortfolio 1.0.0',
                    subtitle: 'Projet DS Développement mobile · IIT Sfax\nRayhan Hammi & Rayen Chabbouh',
                  ),
                  _SettingsTile(
                    icon: Icons.storage_rounded,
                    color: context.palette.teal,
                    title: 'Données locales',
                    subtitle: 'Profils, projets et thème sont enregistrés sur l’appareil (SharedPreferences).',
                  ),
                  _SettingsTile(
                    icon: Icons.cloud_outlined,
                    color: context.palette.lavender,
                    title: 'API externe',
                    subtitle: 'Dépôts publics récupérés via l’API REST GitHub.',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Revient au portfolio puis lance l'action demandée.
  VoidCallback _popThen(VoidCallback action) {
    return () {
      Navigator.pop(context);
      action();
    };
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.palette.gold,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.onTap,
    this.tileKey,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Key? tileKey;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: tileKey,
      leading: _LeadingIcon(icon: icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(color: context.palette.textSecondary),
            ),
      trailing: onTap == null
          ? null
          : Icon(Icons.chevron_right_rounded, color: color),
      onTap: onTap,
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
