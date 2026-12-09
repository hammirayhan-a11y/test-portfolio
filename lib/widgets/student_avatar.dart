import 'package:flutter/material.dart';

import '../models/student_profile.dart';
import '../theme/app_colors.dart';

/// Affiche l'avatar officiel circulaire d'un étudiant avec bordure dorée/accent et ombre.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    required this.profile,
    this.size = 64,
    this.borderWidth = 2.2,
    this.ringColor,
    this.showShadow = true,
    super.key,
  });

  final StudentProfile profile;
  final double size;
  final double borderWidth;
  final Color? ringColor;
  final bool showShadow;

  Color get _defaultRingColor {
    switch (profile.studentId) {
      case StudentProfile.rayhanId:
        return AppColors.rayhanAccent;
      case StudentProfile.rayenId:
        return AppColors.rayenAccent;
      default:
        return AppColors.gold;
    }
  }

  String get _initials {
    final source = (profile.fullName ?? profile.studentId).trim();
    final parts = source
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    if (parts.isEmpty) return '?';
    return parts.map((part) => part[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRing = ringColor ?? _defaultRingColor;
    final assetPath = profile.resolvedAvatarAsset;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gold, effectiveRing],
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: effectiveRing.withValues(alpha: 0.22),
                  blurRadius: size * 0.26,
                  offset: Offset(0, size * 0.08),
                ),
              ]
            : null,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.palette.surface,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          width: size,
          height: size,
          filterQuality: FilterQuality.high,
          semanticLabel: 'Avatar de ${profile.fullName ?? profile.studentId}',
          errorBuilder: (context, _, _) => Center(
            child: Text(
              _initials,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: effectiveRing, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    );
  }
}
