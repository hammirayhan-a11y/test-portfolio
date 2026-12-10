import 'package:flutter/material.dart';

import '../models/github_repository.dart';
import '../models/profile_entry.dart';
import '../theme/app_colors.dart';

/// Compétences phares avec une barre de progression (LinearProgressIndicator).
class SkillLevelsList extends StatelessWidget {
  const SkillLevelsList({
    required this.levels,
    required this.accent,
    super.key,
  });

  final List<SkillLevel> levels;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final skill in levels) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  skill.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${skill.level} %',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: accent, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: skill.level / 100,
              minHeight: 8,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.12),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

/// Frise du parcours : formation et expériences, de la plus récente à la plus
/// ancienne (dans l'ordre de la liste).
class TimelineList extends StatelessWidget {
  const TimelineList({required this.entries, required this.accent, super.key});

  final List<ProfileEntry> entries;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (i < entries.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: accent.withValues(alpha: 0.25),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: i < entries.length - 1 ? 20 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (entries[i].period.isNotEmpty)
                          Text(
                            entries[i].period,
                            style: textTheme.labelSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          entries[i].title,
                          style: textTheme.bodyLarge?.copyWith(
                            color: context.palette.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (entries[i].organization.isNotEmpty)
                          Text(
                            entries[i].organization,
                            style: textTheme.bodySmall?.copyWith(
                              color: context.palette.textSecondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        if (entries[i].description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            entries[i].description,
                            style: textTheme.bodyMedium?.copyWith(
                              color: context.palette.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Plusieurs groupes de pastilles (langues, certifications, loisirs…).
class ChipGroups extends StatelessWidget {
  const ChipGroups({required this.groups, required this.accent, super.key});

  /// Titre du groupe → éléments. Les groupes vides ne sont pas affichés.
  final Map<String, List<String>> groups;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final visible = groups.entries.where((e) => e.value.isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          Text(
            visible[i].key.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.palette.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in visible[i].value)
                Chip(
                  label: Text(item),
                  backgroundColor: accent.withValues(alpha: 0.10),
                  side: BorderSide(color: accent.withValues(alpha: 0.25)),
                ),
            ],
          ),
          if (i < visible.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// Résumé GitHub (nombre de dépôts, étoiles, langage le plus utilisé),
/// calculé à partir de l'API REST avec un FutureBuilder.
class GithubSummary extends StatelessWidget {
  const GithubSummary({
    required this.repositories,
    required this.accent,
    required this.onOpen,
    super.key,
  });

  final Future<List<GithubRepository>> repositories;
  final Color accent;
  final VoidCallback onOpen;

  /// Langage le plus fréquent parmi les dépôts, ou null.
  static String? topLanguage(List<GithubRepository> repos) {
    final counts = <String, int>{};
    for (final repo in repos) {
      final language = repo.language;
      if (language == null || language.isEmpty) continue;
      counts[language] = (counts[language] ?? 0) + 1;
    }
    String? best;
    for (final entry in counts.entries) {
      if (best == null || entry.value > counts[best]!) best = entry.key;
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<GithubRepository>>(
      future: repositories,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (snapshot.hasError) {
          return Row(
            children: [
              Icon(
                Icons.cloud_off_rounded,
                color: context.palette.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Résumé GitHub indisponible (connexion ou limite de l’API).',
                  style: TextStyle(color: context.palette.textSecondary),
                ),
              ),
            ],
          );
        }
        final repos = snapshot.data ?? const [];
        final stars = repos.fold<int>(0, (sum, r) => sum + r.stargazersCount);
        final language = topLanguage(repos) ?? '—';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _SummaryTile(
                  label: 'Dépôts publics',
                  value: '${repos.length}',
                  accent: accent,
                ),
                _SummaryTile(label: 'Étoiles', value: '$stars', accent: accent),
                _SummaryTile(
                  label: 'Langage principal',
                  value: language,
                  accent: accent,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Voir tous les dépôts'),
                style: TextButton.styleFrom(foregroundColor: accent),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: context.palette.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: context.palette.textSecondary),
          ),
        ],
      ),
    );
  }
}
