import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Marque visuelle partagée "MyPortfolio — Creative Studio".
class CreativeStudioBrand extends StatelessWidget {
  const CreativeStudioBrand({
    this.subtitle = 'MON PORTFOLIO ÉTUDIANT',
    this.trailing,
    super.key,
  });

  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [context.palette.navy, context.palette.gold],
            ),
            boxShadow: [
              BoxShadow(
                color: context.palette.gold.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.auto_stories_rounded,
            color: AppColors.lightSurface,
            size: 24,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MyPortfolio',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.palette.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.palette.gold,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Halo décoratif subtil pour l'arrière-plan Creative Studio.
class StudioAmbientBackground extends StatelessWidget {
  const StudioAmbientBackground({this.accent, super.key});

  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final primaryGlow = accent ?? context.palette.gold;
    final secondaryGlow = context.palette.navy;

    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.palette.background),
        child: Stack(
          children: [
            Positioned(
              top: -150,
              right: -130,
              child: _StudioGlow(color: primaryGlow, size: 380),
            ),
            Positioned(
              bottom: -200,
              left: -170,
              child: _StudioGlow(color: secondaryGlow, size: 420),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioGlow extends StatelessWidget {
  const _StudioGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.14),
              color.withValues(alpha: 0.04),
              context.palette.background.withValues(alpha: 0),
            ],
            stops: const [0, 0.5, 1],
          ),
        ),
      ),
    );
  }
}
