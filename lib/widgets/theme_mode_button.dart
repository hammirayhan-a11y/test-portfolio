import 'package:flutter/material.dart';

class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({
    required this.isDark,
    required this.onPressed,
    super.key,
  });

  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('theme-mode-button'),
    tooltip: isDark ? 'Passer au thème clair' : 'Passer au thème sombre',
    onPressed: onPressed,
    icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
  );
}
