import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/github_repository.dart';
import '../models/student_profile.dart';
import '../services/github_service.dart';
import '../theme/app_colors.dart';
import '../widgets/creative_studio_brand.dart';
import '../widgets/student_avatar.dart';

class GithubRepositoriesPage extends StatefulWidget {
  const GithubRepositoriesPage({
    required this.profile,
    this.service,
    super.key,
  });

  final StudentProfile profile;
  final GithubService? service;

  @override
  State<GithubRepositoriesPage> createState() => _GithubRepositoriesPageState();
}

class _GithubRepositoriesPageState extends State<GithubRepositoriesPage> {
  late final GithubService _service;

  /// Requête en cours vers l'API REST GitHub, affichée avec un FutureBuilder
  /// (même principe que la météo Open-Meteo de l'Atelier 7).
  Future<List<GithubRepository>>? _repositoriesFuture;

  StudentProfile get profile => widget.profile;

  String? get _username {
    final username = profile.githubUsername?.trim();
    return username == null || username.isEmpty ? null : username;
  }

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? GithubService();
    _repositoriesFuture = _fetchRepositories();
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  /// Retourne `null` si aucun compte GitHub n'est renseigné.
  Future<List<GithubRepository>>? _fetchRepositories() {
    final username = _username;
    if (username == null) return null;
    return _service.getRepositories(username);
  }

  /// Relance l'appel : setState remplace le Future et le FutureBuilder
  /// repasse automatiquement par l'état « chargement ».
  Future<void> _reload() async {
    final future = _fetchRepositories();
    setState(() {
      _repositoriesFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // L'erreur est affichée par le FutureBuilder.
    }
  }

  Future<void> _openUrl(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        _showMessage('Impossible d’ouvrir ce lien sur cet appareil.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible d’ouvrir ce lien sur cet appareil.');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorText(Object? error) {
    return error is GithubServiceException
        ? error.message
        : 'Une erreur inattendue est survenue pendant le chargement.';
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(profile.studentId);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('github-back-button'),
          tooltip: 'Retour au portfolio',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Dépôts GitHub'),
        actions: [
          if (_username != null)
            IconButton(
              key: const ValueKey('github-refresh-button'),
              tooltip: 'Actualiser',
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: Stack(
        children: [
          StudioAmbientBackground(accent: accent),
          SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: _reload,
              color: accent,
              backgroundColor: context.palette.surface,
              child: FutureBuilder<List<GithubRepository>>(
                future: _repositoriesFuture,
                builder: (context, snapshot) => _buildContent(accent, snapshot),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Choisit le panneau à afficher selon l'état du [snapshot].
  Widget _buildStatePanel(
    Color accent,
    AsyncSnapshot<List<GithubRepository>> snapshot,
  ) {
    if (_repositoriesFuture == null) {
      return _AccountMissingPanel(accent: accent);
    }
    if (snapshot.connectionState != ConnectionState.done) {
      return _LoadingPanel(accent: accent);
    }
    if (snapshot.hasError) {
      return _ErrorPanel(
        message: _errorText(snapshot.error),
        accent: accent,
        onRetry: _reload,
      );
    }
    return _EmptyRepositoriesPanel(profile: profile, accent: accent);
  }

  Widget _buildContent(
    Color accent,
    AsyncSnapshot<List<GithubRepository>> snapshot,
  ) {
    final repositories = snapshot.connectionState == ConnectionState.done
        ? (snapshot.data ?? const <GithubRepository>[])
        : const <GithubRepository>[];

    // ListView.builder : l'élément 0 est l'en-tête, puis un dépôt par ligne.
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      itemCount: repositories.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _centered(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GithubProfileHeader(
                  profile: profile,
                  username: _username,
                  accent: accent,
                  onOpenProfile: _username == null
                      ? null
                      : () => _openUrl(Uri.https('github.com', '/$_username')),
                ),
                const SizedBox(height: 24),
                if (repositories.isEmpty)
                  _buildStatePanel(accent, snapshot)
                else ...[
                  _RepositoryListHeading(
                    count: repositories.length,
                    accent: accent,
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          );
        }

        final repository = repositories[index - 1];
        return _centered(
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _RepositoryCard(
              key: ValueKey('github-repository-${repository.id}'),
              repository: repository,
              accent: accent,
              onOpen: () {
                final uri = Uri.tryParse(repository.htmlUrl);
                if (uri != null) _openUrl(uri);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _centered(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: child,
    ),
  );
}

class _GithubProfileHeader extends StatelessWidget {
  const _GithubProfileHeader({
    required this.profile,
    required this.username,
    required this.accent,
    required this.onOpenProfile,
  });

  final StudentProfile profile;
  final String? username;
  final Color accent;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.palette.surface,
            context.palette.card,
            accent.withValues(alpha: 0.09),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final identity = Row(
            children: [
              StudentAvatar(profile: profile, size: 58, ringColor: accent),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName?.trim().isNotEmpty == true
                          ? profile.fullName!.trim()
                          : 'Portfolio ${profile.studentId}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      username == null ? 'Compte GitHub' : '@$username',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: context.palette.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          );
          final profileButton = OutlinedButton.icon(
            key: const ValueKey('open-github-profile-button'),
            onPressed: onOpenProfile,
            icon: const Icon(Icons.open_in_new_rounded, size: 17),
            label: const Text('Voir le profil'),
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent.withValues(alpha: 0.45)),
              minimumSize: const Size(0, 46),
            ),
          );

          if (constraints.maxWidth > 520) {
            return Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: 16),
                profileButton,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [identity, const SizedBox(height: 16), profileButton],
          );
        },
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _StatePanel(
      accent: accent,
      icon: Icons.sync_rounded,
      title: 'Connexion à GitHub',
      message: 'Chargement des dépôts publics…',
      child: Padding(
        padding: const EdgeInsets.only(top: 22),
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: accent),
        ),
      ),
    );
  }
}

class _EmptyRepositoriesPanel extends StatelessWidget {
  const _EmptyRepositoriesPanel({required this.profile, required this.accent});

  final StudentProfile profile;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _StatePanel(
      accent: accent,
      icon: Icons.auto_awesome_rounded,
      eyebrow: 'ESPACE PUBLIC',
      title: 'Aucun dépôt public pour le moment',
      message:
          'Les dépôts publics de ${profile.fullName ?? 'ce profil'} apparaîtront ici dès qu’ils seront disponibles.',
    );
  }
}

class _AccountMissingPanel extends StatelessWidget {
  const _AccountMissingPanel({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return _StatePanel(
      accent: accent,
      icon: Icons.person_search_rounded,
      title: 'Compte GitHub non renseigné',
      message:
          'Le nom de compte GitHub de ce portfolio n’est pas encore renseigné.',
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({
    required this.message,
    required this.accent,
    required this.onRetry,
  });

  final String message;
  final Color accent;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _StatePanel(
      accent: Theme.of(context).colorScheme.error,
      icon: Icons.cloud_off_rounded,
      title: 'Chargement impossible',
      message: message,
      child: Padding(
        padding: const EdgeInsets.only(top: 22),
        child: FilledButton.icon(
          key: const ValueKey('github-retry-button'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Réessayer'),
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: AppColors.lightSurface,
          ),
        ),
      ),
    );
  }
}

class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.accent,
    required this.icon,
    required this.title,
    required this.message,
    this.eyebrow,
    this.child,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String message;
  final String? eyebrow;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 38),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.12),
              border: Border.all(color: accent.withValues(alpha: 0.30)),
            ),
            child: Icon(icon, size: 31, color: accent),
          ),
          if (eyebrow != null) ...[
            const SizedBox(height: 18),
            Text(
              eyebrow!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.7,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: context.palette.textPrimary,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.palette.textSecondary, height: 1.6),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class _RepositoryListHeading extends StatelessWidget {
  const _RepositoryListHeading({required this.count, required this.accent});

  final int count;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dépôts publics',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.palette.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Récupérés en direct via l’API REST GitHub',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.textSecondary),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.26)),
          ),
          child: Text(
            '$count',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: accent, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _RepositoryCard extends StatelessWidget {
  const _RepositoryCard({
    required this.repository,
    required this.accent,
    required this.onOpen,
    super.key,
  });

  final GithubRepository repository;
  final Color accent;
  final VoidCallback onOpen;

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    return '$d/$m/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final description = repository.description?.trim();
    final language = repository.language?.trim();

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: context.palette.border),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.code_rounded, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  repository.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              description,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.palette.textSecondary, height: 1.5),
            ),
          ],
          ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _MetricBadge(
                  icon: Icons.star_rounded,
                  iconColor: context.palette.gold,
                  value: '${repository.stargazersCount}',
                ),
                if (repository.forksCount != null)
                  _MetricBadge(
                    icon: Icons.call_split_rounded,
                    iconColor: context.palette.teal,
                    value: '${repository.forksCount}',
                  ),
                if (language != null && language.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: accent.withValues(alpha: 0.22)),
                    ),
                    child: Text(
                      language,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (repository.updatedAt != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.update_rounded,
                        size: 14,
                        color: context.palette.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Mis à jour le ${_formatDate(repository.updatedAt!)}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.palette.textSecondary),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: ValueKey('open-repository-${repository.id}'),
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: const Text('Voir sur GitHub'),
              style: TextButton.styleFrom(foregroundColor: accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.icon,
    required this.iconColor,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 5),
          Text(
            value,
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
