import 'package:flutter/material.dart';

import '../models/personal_project.dart';
import '../models/student_profile.dart';
import '../theme/app_colors.dart';
import '../utils/project_validation.dart';

class ProjectFormPage extends StatefulWidget {
  const ProjectFormPage({required this.profile, this.project, super.key});

  final StudentProfile profile;
  final PersonalProject? project;
  bool get isEditing => project != null;

  @override
  State<ProjectFormPage> createState() => _ProjectFormPageState();
}

class _ProjectFormPageState extends State<ProjectFormPage> {
  static const _categories = [
    'Développement web',
    'Développement mobile',
    'Application desktop',
    'Intelligence artificielle',
    'Data Science / Business Intelligence',
    'Cybersécurité',
    'Jeu vidéo',
    'Autre',
  ];
  static const _statuses = ['En cours', 'Terminé', 'En pause'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _shortDescription;
  late final TextEditingController _detailedDescription;
  late final TextEditingController _language;
  late final TextEditingController _role;
  late final TextEditingController _teamSize;
  late final TextEditingController _technologyInput;
  late final TextEditingController _githubUrl;
  late final TextEditingController _demoUrl;
  late final TextEditingController _documentationUrl;
  late final FocusNode _technologyFocus;

  late String? _category;
  late String _status;
  late bool _isTeamProject;
  late DateTime? _startDate;
  late DateTime? _endDate;
  late List<String> _technologies;
  String? _technologyError;
  String? _dateError;
  bool _attemptedSave = false;
  bool _submitting = false;

  Color get _accent => context.studentAccent(widget.profile.studentId);

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    _title = TextEditingController(text: project?.title ?? '');
    _subtitle = TextEditingController(text: project?.subtitle ?? '');
    _shortDescription = TextEditingController(
      text: project?.shortDescription.isNotEmpty == true
          ? project!.shortDescription
          : project?.description ?? '',
    );
    _detailedDescription = TextEditingController(
      text: project?.detailedDescription.isNotEmpty == true
          ? project!.detailedDescription
          : project?.description ?? '',
    );
    _language = TextEditingController(text: project?.mainLanguage ?? '');
    _role = TextEditingController(text: project?.role ?? '');
    _teamSize = TextEditingController(text: '${project?.teamSize ?? 2}');
    _technologyInput = TextEditingController();
    _technologyFocus = FocusNode();
    _technologies = [...?project?.technologies];
    _category = project == null
        ? null
        : _categories.contains(project.category)
        ? project.category
        : 'Autre';
    _status = _statuses.contains(project?.status)
        ? project!.status
        : 'En cours';
    _isTeamProject = project?.isTeamProject ?? false;
    if (!_isTeamProject) _teamSize.text = '1';
    _startDate = project?.startDate;
    _endDate = project?.endDate;
    _githubUrl = TextEditingController(text: project?.githubUrl ?? '');
    _demoUrl = TextEditingController(
      text: project?.demoUrl ?? project?.projectUrl ?? '',
    );
    _documentationUrl = TextEditingController(
      text: project?.documentationUrl ?? '',
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _subtitle,
      _shortDescription,
      _detailedDescription,
      _language,
      _role,
      _teamSize,
      _technologyInput,
      _githubUrl,
      _demoUrl,
      _documentationUrl,
    ]) {
      controller.dispose();
    }
    _technologyFocus.dispose();
    super.dispose();
  }

  bool get _canEditProject =>
      widget.project == null ||
      widget.project!.studentId == widget.profile.studentId;

  void _addTechnology() {
    final value = _technologyInput.text.trim();
    if (value.isEmpty) return;
    final exists = ProjectValidation.containsTechnology(_technologies, value);
    if (exists) {
      setState(() => _technologyError = 'Cette technologie est déjà ajoutée.');
      return;
    }
    setState(() {
      _technologies = [..._technologies, value];
      _technologyInput.clear();
      _technologyError = null;
    });
    _technologyFocus.requestFocus();
  }

  void _removeTechnology(String value) {
    setState(() {
      _technologies.remove(value);
      if (_technologies.isEmpty) {
        _technologyError = 'Ajoutez au moins une technologie.';
      }
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final existing = start ? _startDate : _endDate;
    final selectedDate = existing != null && existing.isAfter(_dateOnly(now))
        ? _dateOnly(now)
        : existing ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(1970),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: start ? 'Date de début' : 'Date de fin',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _startDate = _dateOnly(picked);
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _dateError = 'La date de fin doit suivre la date de début.';
        } else {
          _dateError = null;
        }
      } else {
        _endDate = _dateOnly(picked);
        _dateError = null;
      }
    });
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool _validateDates() {
    final error = ProjectValidation.dates(
      start: _startDate,
      end: _endDate,
      status: _status,
      today: DateTime.now(),
    );
    setState(() => _dateError = error);
    return error == null;
  }

  String? _validateUrl(String? value) => ProjectValidation.url(value);
  Future<void> _saveProject() async {
    if (_submitting) return;
    setState(() {
      _attemptedSave = true;
      _technologyError = _technologies.isEmpty
          ? 'Ajoutez au moins une technologie.'
          : null;
    });
    final validForm = _formKey.currentState?.validate() ?? false;
    final validDates = _validateDates();
    if (!validForm || !validDates || _technologies.isEmpty) return;
    if (!_canEditProject) {
      setState(() => _dateError = 'Ce projet appartient à un autre étudiant.');
      return;
    }

    setState(() => _submitting = true);
    final previous = widget.project;
    final shortDescription = _shortDescription.text.trim();
    final demo = _demoUrl.text.trim();
    final project = PersonalProject(
      id:
          previous?.id ??
          '${widget.profile.studentId}_${DateTime.now().microsecondsSinceEpoch}',
      studentId: previous?.studentId ?? widget.profile.studentId,
      title: _title.text.trim(),
      description: shortDescription,
      technologies: List.unmodifiable(_technologies),
      projectUrl: demo.isEmpty ? null : demo,
      subtitle: _subtitle.text.trim(),
      category: _category!,
      shortDescription: shortDescription,
      detailedDescription: _detailedDescription.text.trim(),
      mainLanguage: _nullable(_language.text),
      isTeamProject: _isTeamProject,
      role: _nullable(_role.text),
      teamSize: _isTeamProject ? int.parse(_teamSize.text) : 1,
      startDate: _startDate,
      endDate: _endDate,
      status: _status,
      githubUrl: _nullable(_githubUrl.text),
      demoUrl: demo.isEmpty ? null : demo,
      documentationUrl: _nullable(_documentationUrl.text),
    );
    if (mounted) Navigator.of(context).pop(project);
  }

  String? _nullable(String value) => value.trim().isEmpty ? null : value.trim();

  String _dateLabel(DateTime? date) => date == null
      ? 'Choisir une date'
      : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  List<String> get _missingFields => [
    if (ProjectValidation.title(_title.text) != null) 'Titre',
    if (_category == null) 'Catégorie',
    if (ProjectValidation.shortDescription(_shortDescription.text) != null)
      'Description courte',
    if (ProjectValidation.detailedDescription(_detailedDescription.text) !=
        null)
      'Description détaillée',
    if (_technologies.isEmpty) 'Technologies',
    if (_startDate == null) 'Date de début',
    if (_status == 'Terminé' && _endDate == null) 'Date de fin',
    if (_isTeamProject &&
        ProjectValidation.teamSize(isTeam: true, value: _teamSize.text) != null)
      'Taille de l’équipe',
  ];

  @override
  Widget build(BuildContext context) {
    final invalidOwner = !_canEditProject;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Modifier le projet' : 'Créer un projet',
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey('save-project-button'),
                      onPressed: invalidOwner || _submitting
                          ? null
                          : _saveProject,
                      icon: _submitting
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              widget.isEditing
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                            ),
                      label: Text(
                        widget.isEditing
                            ? 'Enregistrer le projet'
                            : 'Créer le projet',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: AppColors.lightSurface,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: invalidOwner
                          ? _OwnerError(
                              profileName:
                                  widget.profile.fullName ??
                                  widget.profile.studentId,
                            )
                          : Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _IntroCard(
                                    profile: widget.profile,
                                    editing: widget.isEditing,
                                    accent: _accent,
                                  ),
                                  const SizedBox(height: 20),
                                  _SectionCard(
                                    icon: Icons.badge_outlined,
                                    color: context.palette.coral,
                                    title: 'Identité du projet',
                                    subtitle: 'Présentez le projet avec les informations essentielles.',
                                    child: Column(
                                      children: [
                                        _textField(
                                          'project-title-field',
                                          _title,
                                          'Titre du projet *',
                                          'Ex. Application de gestion',
                                          maxLength: 80,
                                          validator: ProjectValidation.title,
                                        ),
                                        const SizedBox(height: 14),
                                        _textField(
                                          'project-subtitle-field',
                                          _subtitle,
                                          'Sous-titre (facultatif)',
                                          'Une courte phrase',
                                          maxLength: 120,
                                        ),
                                        const SizedBox(height: 14),
                                        DropdownButtonFormField<String>(
                                          key: const ValueKey(
                                            'project-category-field',
                                          ),
                                          initialValue: _category,
                                          decoration: const InputDecoration(
                                            labelText: 'Catégorie *',
                                            prefixIcon: Icon(
                                              Icons.category_outlined,
                                            ),
                                          ),
                                          items: _categories
                                              .map(
                                                (item) => DropdownMenuItem(
                                                  value: item,
                                                  child: Text(item),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (value) =>
                                              setState(() => _category = value),
                                          validator: (value) => value == null
                                              ? 'Choisissez une catégorie.'
                                              : null,
                                        ),
                                        const SizedBox(height: 14),
                                        _textField(
                                          'project-description-field',
                                          _shortDescription,
                                          'Description courte *',
                                          '20 à 250 caractères',
                                          minLines: 2,
                                          maxLines: 3,
                                          maxLength: 250,
                                          validator: ProjectValidation
                                              .shortDescription,
                                        ),
                                        const SizedBox(height: 14),
                                        _textField(
                                          'project-detailed-description-field',
                                          _detailedDescription,
                                          'Description détaillée *',
                                          'Expliquez le contexte, les choix et le résultat (40 à 2 000 caractères).',
                                          minLines: 4,
                                          maxLines: 8,
                                          maxLength: 2000,
                                          validator: ProjectValidation
                                              .detailedDescription,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _SectionCard(
                                    icon: Icons.code_rounded,
                                    color: context.palette.teal,
                                    title: 'Détails techniques',
                                    subtitle: 'Technologies, langage et contribution.',
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Technologies *',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 9),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TextField(
                                                key: const ValueKey(
                                                  'project-technologies-field',
                                                ),
                                                controller: _technologyInput,
                                                focusNode: _technologyFocus,
                                                textInputAction:
                                                    TextInputAction.done,
                                                onSubmitted: (_) =>
                                                    _addTechnology(),
                                                decoration:
                                                    const InputDecoration(
                                                      hintText: 'Saisir une technologie',
                                                      prefixIcon: Icon(
                                                        Icons.terminal_rounded,
                                                      ),
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton.filledTonal(
                                              key: const ValueKey(
                                                'add-technology-button',
                                              ),
                                              onPressed: _addTechnology,
                                              tooltip: 'Ajouter',
                                              icon: const Icon(
                                                Icons.add_rounded,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (_technologies.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            children: _technologies
                                                .map(
                                                  (technology) => InputChip(
                                                    key: ValueKey(
                                                      'technology-chip-${technology.toLowerCase()}',
                                                    ),
                                                    label: Text(technology),
                                                    onDeleted: () =>
                                                        _removeTechnology(
                                                          technology,
                                                        ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ],
                                        if (_technologyError != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            child: Text(
                                              _technologyError!,
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error,
                                              ),
                                            ),
                                          ),
                                        const SizedBox(height: 14),
                                        _textField(
                                          'project-language-field',
                                          _language,
                                          'Langage principal (facultatif)',
                                          'Ex. Dart',
                                          validator: (value) =>
                                              ProjectValidation.optionalTextWithLetters(
                                                value,
                                                label: 'Le langage principal',
                                                maxLength: 60,
                                              ),
                                        ),
                                        const SizedBox(height: 18),
                                        Text(
                                          'Type de projet',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        SegmentedButton<bool>(
                                          segments: const [
                                            ButtonSegment(
                                              value: false,
                                              label: Text('Individuel'),
                                              icon: Icon(Icons.person_outline),
                                            ),
                                            ButtonSegment(
                                              value: true,
                                              label: Text('En équipe'),
                                              icon: Icon(Icons.groups_outlined),
                                            ),
                                          ],
                                          selected: {_isTeamProject},
                                          onSelectionChanged: (selection) =>
                                              setState(() {
                                                _isTeamProject =
                                                    selection.first;
                                                _teamSize.text = _isTeamProject
                                                    ? '2'
                                                    : '1';
                                              }),
                                        ),
                                        if (_isTeamProject) ...[
                                          const SizedBox(height: 14),
                                          _textField(
                                            'project-role-field',
                                            _role,
                                            'Votre rôle (facultatif)',
                                            'Maximum 100 caractères',
                                            maxLength: 100,
                                            validator: (value) =>
                                                ProjectValidation.optionalTextWithLetters(
                                                  value,
                                                  label: 'Le rôle',
                                                  maxLength: 100,
                                                ),
                                          ),
                                          const SizedBox(height: 14),
                                          _textField(
                                            'project-team-size-field',
                                            _teamSize,
                                            'Taille de l’équipe *',
                                            'De 2 à 20 personnes',
                                            keyboardType: TextInputType.number,
                                            validator: (value) =>
                                                ProjectValidation.teamSize(
                                                  isTeam: _isTeamProject,
                                                  value: value ?? '',
                                                ),
                                          ),
                                        ] else
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              'Projet individuel · 1 personne',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: context
                                                        .palette
                                                        .textSecondary,
                                                  ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _SectionCard(
                                    icon: Icons.event_outlined,
                                    color: context.palette.yellow,
                                    title: 'Période et statut',
                                    subtitle: 'Les dates sont choisies manuellement, sans valeur préremplie.',
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        DropdownButtonFormField<String>(
                                          key: const ValueKey(
                                            'project-status-field',
                                          ),
                                          initialValue: _status,
                                          decoration: const InputDecoration(
                                            labelText: 'Statut',
                                            prefixIcon: Icon(
                                              Icons.flag_outlined,
                                            ),
                                          ),
                                          items: _statuses
                                              .map(
                                                (status) => DropdownMenuItem(
                                                  value: status,
                                                  child: Text(status),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (value) => setState(
                                            () => _status = value ?? 'En cours',
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        LayoutBuilder(
                                          builder: (context, constraints) {
                                            final compact =
                                                constraints.maxWidth < 520;
                                            final start = _DateButton(
                                              buttonKey: const ValueKey(
                                                'project-start-date',
                                              ),
                                              label: 'Début *',
                                              value: _dateLabel(_startDate),
                                              error:
                                                  _startDate == null &&
                                                      _attemptedSave
                                                  ? 'Date requise.'
                                                  : null,
                                              onPressed: () =>
                                                  _pickDate(start: true),
                                            );
                                            final end = _DateButton(
                                              buttonKey: const ValueKey(
                                                'project-end-date',
                                              ),
                                              label: 'Fin (facultatif)',
                                              value: _dateLabel(_endDate),
                                              error: null,
                                              onPressed: () =>
                                                  _pickDate(start: false),
                                              onClear: _endDate == null
                                                  ? null
                                                  : () => setState(() {
                                                      _endDate = null;
                                                      _dateError = null;
                                                    }),
                                            );
                                            return compact
                                                ? Column(
                                                    children: [
                                                      start,
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      end,
                                                    ],
                                                  )
                                                : Row(
                                                    children: [
                                                      Expanded(child: start),
                                                      const SizedBox(width: 12),
                                                      Expanded(child: end),
                                                    ],
                                                  );
                                          },
                                        ),
                                        if (_dateError != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              _dateError!,
                                              key: const ValueKey(
                                                'project-date-error',
                                              ),
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _SectionCard(
                                    icon: Icons.link_rounded,
                                    color: context.palette.lavender,
                                    title: 'Liens et ressources',
                                    subtitle: 'Ajoutez les liens disponibles ; ils restent facultatifs.',
                                    child: Column(
                                      children: [
                                        _urlField(
                                          'project-github-url-field',
                                          _githubUrl,
                                          'Dépôt GitHub',
                                        ),
                                        const SizedBox(height: 14),
                                        _urlField(
                                          'project-url-field',
                                          _demoUrl,
                                          'Démo en ligne',
                                        ),
                                        const SizedBox(height: 14),
                                        _urlField(
                                          'project-documentation-url-field',
                                          _documentationUrl,
                                          'Documentation',
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _ReviewCard(
                                    title: _title.text.trim(),
                                    category: _category,
                                    status: _status,
                                    technologies: _technologies,
                                    missingFields: _attemptedSave
                                        ? _missingFields
                                        : null,
                                    accent: _accent,
                                  ),
                                  SizedBox(
                                    height: viewport.maxHeight > 0 ? 20 : 8,
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
    String key,
    TextEditingController controller,
    String label,
    String hint, {
    int maxLength = 120,
    int minLines = 1,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) => TextFormField(
    key: ValueKey(key),
    controller: controller,
    textCapitalization: TextCapitalization.sentences,
    keyboardType:
        keyboardType ??
        (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
    minLines: minLines,
    maxLines: maxLines,
    maxLength: maxLength,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: maxLines > 1,
    ),
    validator: validator,
    onChanged: (_) => setState(() {}),
  );

  Widget _urlField(
    String key,
    TextEditingController controller,
    String label,
  ) => TextFormField(
    key: ValueKey(key),
    controller: controller,
    keyboardType: TextInputType.url,
    textCapitalization: TextCapitalization.none,
    decoration: InputDecoration(
      labelText: label,
      hintText: 'https://…',
      prefixIcon: const Icon(Icons.open_in_new_rounded),
    ),
    validator: _validateUrl,
  );
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({
    required this.profile,
    required this.editing,
    required this.accent,
  });
  final StudentProfile profile;
  final bool editing;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: accent.withValues(alpha: .35)),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: .08),
          blurRadius: 24,
          offset: const Offset(0, 9),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            editing ? Icons.edit_note_rounded : Icons.auto_awesome_rounded,
            color: accent,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                editing
                    ? 'Affinez votre réalisation'
                    : 'Donnez forme à votre idée',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                profile.fullName ?? profile.studentId,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.textSecondary),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: context.palette.border),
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
                color: color.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.palette.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        child,
      ],
    ),
  );
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.buttonKey,
    required this.label,
    required this.value,
    required this.onPressed,
    this.error,
    this.onClear,
  });
  final Key buttonKey;
  final String label;
  final String value;
  final VoidCallback onPressed;
  final String? error;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 7),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          key: buttonKey,
          onPressed: onPressed,
          icon: const Icon(Icons.calendar_month_rounded),
          label: Text(value, overflow: TextOverflow.ellipsis),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          ),
        ),
      ),
      if (onClear != null)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onClear,
            child: const Text('Effacer la date'),
          ),
        ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ],
  );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.title,
    required this.category,
    required this.status,
    required this.technologies,
    required this.missingFields,
    required this.accent,
  });
  final String title;
  final String? category;
  final String status;
  final List<String> technologies;
  final List<String>? missingFields;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.palette.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.fact_check_outlined, color: context.palette.teal),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Aperçu du projet',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(
                title.isEmpty ? 'Votre titre apparaîtra ici' : title,
                style: TextStyle(color: accent, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${category ?? 'Catégorie à choisir'} · $status · ${technologies.length} technologie(s)',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.palette.textSecondary),
              ),
              if (missingFields != null && missingFields!.isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(
                  'À compléter : ${missingFields!.join(', ')}.',
                  key: const ValueKey('project-missing-summary'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ] else if (missingFields != null) ...[
                const SizedBox(height: 7),
                Text(
                  'Les champs obligatoires sont prêts.',
                  style: TextStyle(color: context.palette.teal),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _OwnerError extends StatelessWidget {
  const _OwnerError({required this.profileName});
  final String profileName;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            color: Theme.of(context).colorScheme.error,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            'Projet inaccessible',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Ce projet n’appartient pas au portfolio de $profileName.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
