import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/personal_project.dart';
import '../models/student_profile.dart';
import '../services/local_storage_service.dart';
import '../theme/app_colors.dart';
import '../widgets/creative_studio_brand.dart';
import '../widgets/student_avatar.dart';
import 'project_form_page.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({required this.profile, this.readOnly = false, super.key});

  final StudentProfile profile;

  /// `true` quand on consulte les projets du binôme : aucun ajout,
  /// aucune modification ni suppression possible.
  final bool readOnly;

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  static const LocalStorageService _storage = LocalStorageService();
  static const _statusFilters = ['Tous', 'En cours', 'Terminé', 'En pause'];

  List<PersonalProject> _projects = [];
  String _selectedFilter = 'Tous';
  bool _isLoading = true;
  String? _errorMessage;

  static const _sortOptions = [
    'Plus récents',
    'Plus anciens',
    'Titre (A → Z)',
    'Statut',
  ];

  final _searchController = TextEditingController();
  String _search = '';
  String _sortBy = _sortOptions.first;

  /// Projets affichés : filtre par statut, recherche (titre, catégorie,
  /// technologies), puis tri choisi.
  List<PersonalProject> get _filteredProjects {
    final query = _search.trim().toLowerCase();
    final result = _projects.where((project) {
      if (_selectedFilter != 'Tous' && project.status != _selectedFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      final searchable = [
        project.title,
        project.category,
        project.mainLanguage ?? '',
        ...project.technologies,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();

    final oldest = DateTime(1970);
    switch (_sortBy) {
      case 'Plus anciens':
        result.sort(
          (a, b) => (a.startDate ?? oldest).compareTo(b.startDate ?? oldest),
        );
      case 'Titre (A → Z)':
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case 'Statut':
        result.sort(
          (a, b) => _statusFilters
              .indexOf(a.status)
              .compareTo(_statusFilters.indexOf(b.status)),
        );
      default:
        result.sort(
          (a, b) => (b.startDate ?? oldest).compareTo(a.startDate ?? oldest),
        );
    }
    return result;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final projects = await _storage.getProjects(widget.profile.studentId);
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Impossible de charger les projets. $error';
      });
    }
  }

  Future<void> _openForm({PersonalProject? project}) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final result = await Navigator.of(context).push<PersonalProject>(
      MaterialPageRoute(
        builder: (_) =>
            ProjectFormPage(profile: widget.profile, project: project),
      ),
    );

    if (result == null || !mounted) return;

    try {
      if (project == null) {
        await _storage.addProject(result);
      } else {
        await _storage.updateProject(result);
      }
      await _loadProjects(showLoading: false);
      if (!mounted) return;
      _showMessage(project == null ? 'Projet ajouté.' : 'Projet modifié.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Enregistrement impossible. $error', isError: true);
    }
  }

  Future<void> _confirmAndDelete(PersonalProject project) async {
    final accent = context.studentAccent(widget.profile.studentId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.palette.surface,
        icon: Icon(Icons.delete_outline_rounded, color: accent),
        title: const Text('Supprimer ce projet ?'),
        content: Text(
          '« ${project.title} » sera supprimé définitivement de ce portfolio.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete-project'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: AppColors.lightSurface,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final deleted = await _storage.deleteProject(
        project.id,
        widget.profile.studentId,
      );
      await _loadProjects(showLoading: false);
      if (!mounted) return;
      _showMessage(
        deleted
            ? 'Projet supprimé.'
            : 'Le projet est introuvable pour ce profil.',
        isError: !deleted,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage('Suppression impossible. $error', isError: true);
    }
  }

  void _openDetails(PersonalProject project) {
    final accent = context.studentAccent(widget.profile.studentId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _ProjectDetailSheet(
        project: project,
        accent: accent,
        onOpenUrl: _openExternalUrl,
        onEdit: widget.readOnly
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                _openForm(project: project);
              },
        onDelete: widget.readOnly
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                _confirmAndDelete(project);
              },
      ),
    );
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return;
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        _showMessage('Impossible d’ouvrir ce lien.', isError: true);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Impossible d’ouvrir ce lien.', isError: true);
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.fixed,
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : context.palette.navy,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(widget.profile.studentId);
    final studentName = widget.profile.fullName?.trim();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('projects-back-button'),
          tooltip: 'Retour au portfolio',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(widget.readOnly ? 'Projets' : 'Mes projets'),
        actions: [
          if (!widget.readOnly)
            IconButton(
              key: const ValueKey('add-project-button'),
              tooltip: 'Ajouter un projet',
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          StudioAmbientBackground(accent: accent),
          SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: _loadProjects,
              color: accent,
              backgroundColor: context.palette.surface,
              child: _buildContent(studentName, accent),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton.extended(
              key: const ValueKey('projects-fab'),
              onPressed: () => _openForm(),
              backgroundColor: accent,
              foregroundColor: AppColors.lightSurface,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nouveau projet'),
            ),
    );
  }

  Widget _buildContent(String? studentName, Color accent) {
    if (_isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 180),
          Center(child: CircularProgressIndicator(color: accent)),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Chargement des projets…',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.palette.textSecondary),
            ),
          ),
        ],
      );
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          _MessageState(
            icon: Icons.cloud_off_rounded,
            title: 'Chargement impossible',
            message: _errorMessage!,
            accent: Theme.of(context).colorScheme.error,
            actionLabel: 'Réessayer',
            onAction: _loadProjects,
          ),
        ],
      );
    }

    final visibleProjects = _filteredProjects;

    // ListView.builder (Atelier 7) : l'élément 0 est l'en-tête,
    // les suivants sont les cartes de projets construites à la demande.
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
      itemCount: visibleProjects.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _centered(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProjectsHeader(
                  profile: widget.profile,
                  studentName: studentName,
                  count: _projects.length,
                  accent: accent,
                ),
                if (_projects.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildSearchAndSort(accent),
                  const SizedBox(height: 12),
                  _buildFilters(accent),
                ],
                const SizedBox(height: 18),
                if (_projects.isEmpty)
                  _MessageState(
                    icon: Icons.folder_open_rounded,
                    title: widget.readOnly
                        ? 'Aucun projet pour le moment'
                        : 'Votre espace commence ici',
                    message: widget.readOnly
                        ? 'Ce portfolio ne contient pas encore de projet.'
                        : 'Ajoutez vos réalisations pour les retrouver dans votre portfolio.',
                    accent: accent,
                    actionLabel: widget.readOnly
                        ? null
                        : 'Ajouter mon premier projet',
                    onAction: widget.readOnly ? null : () => _openForm(),
                  )
                else if (visibleProjects.isEmpty)
                  _MessageState(
                    icon: Icons.filter_list_off_rounded,
                    title: 'Aucun projet trouvé',
                    message: 'Modifiez la recherche ou le filtre pour afficher les autres réalisations.',
                    accent: accent,
                    actionLabel: 'Tout afficher',
                    onAction: () => setState(() {
                      _selectedFilter = 'Tous';
                      _search = '';
                      _searchController.clear();
                    }),
                  ),
              ],
            ),
          );
        }

        final project = visibleProjects[index - 1];
        return _centered(
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _ProjectCard(
              key: ValueKey('project-card-${project.id}'),
              project: project,
              accent: accent,
              onTap: () => _openDetails(project),
              onEdit: widget.readOnly
                  ? null
                  : () => _openForm(project: project),
              onDelete: widget.readOnly
                  ? null
                  : () => _confirmAndDelete(project),
            ),
          ),
        );
      },
    );
  }

  /// Limite la largeur du contenu sur tablette.
  Widget _centered(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 840),
      child: child,
    ),
  );

  Widget _buildSearchAndSort(Color accent) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('projects-search-field'),
            controller: _searchController,
            onChanged: (value) => setState(() => _search = value),
            decoration: InputDecoration(
              hintText: 'Rechercher (titre, techno…)',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() {
                        _search = '';
                        _searchController.clear();
                      }),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        DropdownButton<String>(
          key: const ValueKey('projects-sort'),
          value: _sortBy,
          icon: Icon(Icons.sort_rounded, color: accent),
          underline: const SizedBox.shrink(),
          items: _sortOptions
              .map((o) => DropdownMenuItem(value: o, child: Text(o)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _sortBy = value);
          },
        ),
      ],
    );
  }

  Widget _buildFilters(Color accent) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in _statusFilters) ...[
            ChoiceChip(
              label: Text(filter),
              selected: _selectedFilter == filter,
              onSelected: (_) => setState(() => _selectedFilter = filter),
              selectedColor: accent.withValues(alpha: 0.16),
              labelStyle: TextStyle(
                color: _selectedFilter == filter
                    ? accent
                    : context.palette.textSecondary,
                fontWeight: _selectedFilter == filter
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _ProjectsHeader extends StatelessWidget {
  const _ProjectsHeader({
    required this.profile,
    required this.studentName,
    required this.count,
    required this.accent,
  });

  final StudentProfile profile;
  final String? studentName;
  final int count;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          StudentAvatar(profile: profile, size: 54, ringColor: accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  studentName == null || studentName!.isEmpty
                      ? 'Portfolio ${profile.studentId}'
                      : studentName!,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Projets personnels',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.palette.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: accent.withValues(alpha: 0.26)),
            ),
            child: Column(
              children: [
                Text(
                  '$count',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: accent, fontWeight: FontWeight.w800),
                ),
                Text(
                  count == 1 ? 'PROJET' : 'PROJETS',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.palette.textSecondary,
                    letterSpacing: 0.5,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.accent,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color accent;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 34),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 29),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: context.palette.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.palette.textSecondary,
                height: 1.55,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 22),
            FilledButton.icon(
              key: const ValueKey('project-state-action'),
              onPressed: onAction,
              icon: Icon(
                actionLabel == 'Réessayer'
                    ? Icons.refresh_rounded
                    : actionLabel == 'Tout afficher'
                    ? Icons.filter_alt_off_rounded
                    : Icons.add_rounded,
              ),
              label: Text(actionLabel!),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: AppColors.lightSurface,
                minimumSize: const Size(0, 48),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.accent,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  final PersonalProject project;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  bool get _canEdit => onEdit != null && onDelete != null;

  @override
  Widget build(BuildContext context) {
    final technologies = project.technologies
        .map((technology) => technology.trim())
        .where((technology) => technology.isNotEmpty)
        .toList();
    final hasDescription = project.description.trim().isNotEmpty;
    final hasUrl =
        (project.demoUrl ?? project.projectUrl ?? project.githubUrl)
            ?.trim()
            .isNotEmpty ??
        false;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.palette.border),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.layers_rounded, color: accent),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        project.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: context.palette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ),
                  if (_canEdit)
                    PopupMenuButton<String>(
                      tooltip: 'Actions du projet',
                      color: context.palette.surface,
                      onSelected: (action) {
                        if (action == 'details') onTap();
                        if (action == 'edit') onEdit!();
                        if (action == 'delete') onDelete!();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'details',
                          child: ListTile(
                            leading: Icon(Icons.visibility_outlined),
                            title: Text('Détails'),
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          ),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(Icons.edit_outlined),
                            title: Text('Modifier'),
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete_outline_rounded),
                            title: Text('Supprimer'),
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          ),
                        ),
                      ],
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.more_horiz_rounded),
                      ),
                    ),
                ],
              ),
              if (project.subtitle.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  project.subtitle.trim(),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: accent, fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ProjectBadge(
                    icon: Icons.category_outlined,
                    label: project.category,
                    color: accent,
                  ),
                  _ProjectBadge(
                    icon: project.status == 'Terminé'
                        ? Icons.check_circle_outline_rounded
                        : Icons.timelapse_rounded,
                    label: project.status,
                    color: project.status == 'Terminé'
                        ? context.palette.teal
                        : context.palette.gold,
                  ),
                  if (project.startDate != null)
                    _ProjectBadge(
                      icon: Icons.calendar_month_outlined,
                      label: _projectPeriod(project),
                      color: context.palette.textSecondary,
                    ),
                ],
              ),
              if (hasDescription) ...[
                const SizedBox(height: 14),
                Text(
                  project.description.trim(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.palette.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
              if (technologies.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final technology in technologies)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.palette.card,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: context.palette.border),
                        ),
                        child: Text(
                          technology,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: context.palette.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                  ],
                ),
              ],
              if (hasUrl) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.link_rounded, size: 17, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (project.demoUrl ??
                                project.projectUrl ??
                                project.githubUrl)!
                            .trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: accent),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 15),
              Divider(color: context.palette.border, height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Détails'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (_canEdit) ...[
                    TextButton.icon(
                      key: ValueKey('edit-project-${project.id}'),
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Modifier'),
                      style: TextButton.styleFrom(foregroundColor: accent),
                    ),
                    const SizedBox(width: 4),
                    TextButton.icon(
                      key: ValueKey('delete-project-${project.id}'),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: const Text('Supprimer'),
                      style: TextButton.styleFrom(
                        foregroundColor: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectDetailSheet extends StatelessWidget {
  const _ProjectDetailSheet({
    required this.project,
    required this.accent,
    required this.onOpenUrl,
    this.onEdit,
    this.onDelete,
  });

  final PersonalProject project;
  final Color accent;
  final Future<void> Function(String url) onOpenUrl;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final details = project.detailedDescription.trim().isNotEmpty
        ? project.detailedDescription.trim()
        : project.description.trim();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              project.title,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (project.subtitle.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                project.subtitle.trim(),
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: accent, fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ProjectBadge(
                  icon: Icons.category_outlined,
                  label: project.category,
                  color: accent,
                ),
                _ProjectBadge(
                  icon: project.status == 'Terminé'
                      ? Icons.check_circle_outline_rounded
                      : Icons.timelapse_rounded,
                  label: project.status,
                  color: project.status == 'Terminé'
                      ? context.palette.teal
                      : context.palette.gold,
                ),
                if (project.mainLanguage != null &&
                    project.mainLanguage!.trim().isNotEmpty)
                  _ProjectBadge(
                    icon: Icons.terminal_rounded,
                    label: project.mainLanguage!.trim(),
                    color: context.palette.textPrimary,
                  ),
                _ProjectBadge(
                  icon: project.isTeamProject
                      ? Icons.groups_outlined
                      : Icons.person_outline,
                  label: project.isTeamProject
                      ? 'Équipe (${project.teamSize})'
                      : 'Individuel',
                  color: context.palette.textSecondary,
                ),
              ],
            ),
            if (project.role != null && project.role!.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Rôle : ${project.role!.trim()}',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
            if (project.startDate != null) ...[
              const SizedBox(height: 8),
              Text(
                'Période : ${_projectPeriod(project)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.textSecondary),
              ),
            ],
            if (details.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Présentation détaillée',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                details,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
            if (project.technologies.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Technologies',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tech in project.technologies)
                    Chip(label: Text(tech)),
                ],
              ),
            ],
            if (_hasLink(project.githubUrl) ||
                _hasLink(project.demoUrl ?? project.projectUrl) ||
                _hasLink(project.documentationUrl)) ...[
              const SizedBox(height: 18),
              Text(
                'Ressources',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (_hasLink(project.githubUrl))
                _ResourceLinkTile(
                  icon: Icons.code_rounded,
                  label: 'Dépôt GitHub',
                  url: project.githubUrl!,
                  accent: accent,
                  onTap: () => onOpenUrl(project.githubUrl!),
                ),
              if (_hasLink(project.demoUrl ?? project.projectUrl))
                _ResourceLinkTile(
                  icon: Icons.open_in_new_rounded,
                  label: 'Démo en ligne',
                  url: (project.demoUrl ?? project.projectUrl)!,
                  accent: accent,
                  onTap: () =>
                      onOpenUrl((project.demoUrl ?? project.projectUrl)!),
                ),
              if (_hasLink(project.documentationUrl))
                _ResourceLinkTile(
                  icon: Icons.description_outlined,
                  label: 'Documentation',
                  url: project.documentationUrl!,
                  accent: accent,
                  onTap: () => onOpenUrl(project.documentationUrl!),
                ),
            ],
            if (onEdit != null && onDelete != null) ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Supprimer'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Modifier'),
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: AppColors.lightSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _hasLink(String? value) => value != null && value.trim().isNotEmpty;
}

class _ResourceLinkTile extends StatelessWidget {
  const _ResourceLinkTile({
    required this.icon,
    required this.label,
    required this.url,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String url;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: accent),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Icon(Icons.arrow_outward_rounded, color: accent, size: 18),
      onTap: onTap,
    );
  }
}

class _ProjectBadge extends StatelessWidget {
  const _ProjectBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: color.withValues(alpha: .25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

String _projectPeriod(PersonalProject project) {
  final start = project.startDate!;
  final startText = '${start.month.toString().padLeft(2, '0')}/${start.year}';
  final end = project.endDate;
  if (end == null) return '$startText · en cours';
  return '$startText – ${end.month.toString().padLeft(2, '0')}/${end.year}';
}
