import 'package:flutter/material.dart';

import '../models/profile_entry.dart';
import '../models/student_profile.dart';
import '../theme/app_colors.dart';
import '../utils/project_validation.dart';

/// Formulaire d'édition des informations personnelles, académiques et compétences.
class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({required this.profile, super.key});

  final StudentProfile profile;

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  static const _skillCategories = [
    'Développement',
    'Langage',
    'Base de données',
    'Technologie',
    'Outil',
    'Domaine',
    'Langue',
    'Autre',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  late final TextEditingController _biography;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _location;
  late final TextEditingController _institution;
  late final TextEditingController _studyProgram;
  late final TextEditingController _academicYear;
  late final TextEditingController _githubUsername;
  late final TextEditingController _skillInput;
  late final TextEditingController _headline;
  late final TextEditingController _objective;
  late final TextEditingController _linkedin;
  late final TextEditingController _languages;
  late final TextEditingController _skillLevels;
  late final TextEditingController _certifications;
  late final TextEditingController _activities;
  late final TextEditingController _softSkills;
  late final TextEditingController _interests;
  late List<ProfileEntry> _education;
  late List<ProfileEntry> _experiences;

  late List<String> _skills;
  String _selectedCategory = _skillCategories.first;
  String? _skillError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _fullName = TextEditingController(text: p.fullName ?? '');
    _biography = TextEditingController(text: p.biography ?? '');
    _email = TextEditingController(text: p.email ?? '');
    _phone = TextEditingController(text: p.phone ?? '');
    _location = TextEditingController(text: p.location ?? '');
    _institution = TextEditingController(text: p.institution ?? '');
    _studyProgram = TextEditingController(text: p.studyProgram ?? '');
    _academicYear = TextEditingController(text: p.academicYear ?? '');
    _githubUsername = TextEditingController(text: p.githubUsername ?? '');
    _skillInput = TextEditingController();
    _skills = List<String>.from(p.skills);
    _headline = TextEditingController(text: p.headline ?? '');
    _objective = TextEditingController(text: p.objective ?? '');
    _linkedin = TextEditingController(text: p.linkedinUrl ?? '');
    _languages = TextEditingController(text: p.languages.join('\n'));
    _skillLevels = TextEditingController(
      text: p.skillLevels.map((s) => '${s.name} : ${s.level}').join('\n'),
    );
    _certifications = TextEditingController(text: p.certifications.join('\n'));
    _activities = TextEditingController(text: p.activities.join('\n'));
    _softSkills = TextEditingController(text: p.softSkills.join('\n'));
    _interests = TextEditingController(text: p.interests.join('\n'));
    _education = List<ProfileEntry>.from(p.education);
    _experiences = List<ProfileEntry>.from(p.experiences);
  }

  @override
  void dispose() {
    for (final controller in [
      _fullName,
      _biography,
      _email,
      _phone,
      _location,
      _institution,
      _studyProgram,
      _academicYear,
      _githubUsername,
      _skillInput,
      _headline,
      _objective,
      _linkedin,
      _languages,
      _skillLevels,
      _certifications,
      _activities,
      _softSkills,
      _interests,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _nullable(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _addSkill() {
    final name = _skillInput.text.trim();
    if (name.isEmpty) {
      setState(() => _skillError = 'Saisissez une compétence avant d’ajouter.');
      return;
    }
    final textError = ProjectValidation.optionalTextWithLetters(
      name,
      label: 'La compétence',
      maxLength: 60,
    );
    if (textError != null) {
      setState(() => _skillError = textError);
      return;
    }

    final formatted = _selectedCategory == 'Autre'
        ? name
        : '$_selectedCategory : $name';
    final duplicate = _skills.any(
      (existing) => existing.trim().toLowerCase() == formatted.toLowerCase(),
    );
    if (duplicate) {
      setState(
        () => _skillError = 'Cette compétence figure déjà dans la liste.',
      );
      return;
    }

    setState(() {
      _skills = [..._skills, formatted];
      _skillInput.clear();
      _skillError = null;
    });
  }

  void _removeSkill(String value) {
    setState(() {
      _skills.remove(value);
    });
  }

  /// Découpe un champ « un élément par ligne » en liste.
  List<String> _lines(String raw) => raw
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  /// Lit les lignes « Compétence : niveau » (niveau de 0 à 100).
  List<SkillLevel> _parseSkillLevels(String raw) {
    final result = <SkillLevel>[];
    for (final line in _lines(raw)) {
      final separator = line.lastIndexOf(':');
      final name = line.substring(0, separator).trim();
      final level = int.parse(line.substring(separator + 1).trim());
      result.add(SkillLevel(name: name, level: level));
    }
    return result;
  }

  String? _validateSkillLevels(String? raw) {
    for (final line in _lines(raw ?? '')) {
      final separator = line.lastIndexOf(':');
      final level = separator <= 0
          ? null
          : int.tryParse(line.substring(separator + 1).trim());
      if (level == null || level < 0 || level > 100) {
        return 'Format attendu : « Flutter : 80 » (niveau de 0 à 100), '
            'une compétence par ligne.';
      }
    }
    return null;
  }

  /// Ouvre un formulaire (showModalBottomSheet) pour ajouter ou modifier
  /// une ligne du parcours. Renvoie null si l'utilisateur annule.
  Future<ProfileEntry?> _openEntrySheet({
    required String sheetTitle,
    ProfileEntry? entry,
  }) {
    return showModalBottomSheet<ProfileEntry>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EntrySheet(title: sheetTitle, entry: entry),
    );
  }

  Future<void> _addOrEditEntry(
    List<ProfileEntry> list,
    String sheetTitle, [
    int? index,
  ]) async {
    final result = await _openEntrySheet(
      sheetTitle: sheetTitle,
      entry: index == null ? null : list[index],
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        list.add(result);
      } else {
        list[index] = result;
      }
    });
  }

  void _save() {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final updated = StudentProfile(
      studentId: widget.profile.studentId,
      fullName: _fullName.text.trim(),
      headline: _nullable(_headline.text),
      objective: _nullable(_objective.text),
      linkedinUrl: _nullable(_linkedin.text),
      skillLevels: _parseSkillLevels(_skillLevels.text),
      languages: _lines(_languages.text),
      education: List.unmodifiable(_education),
      experiences: List.unmodifiable(_experiences),
      certifications: _lines(_certifications.text),
      activities: _lines(_activities.text),
      softSkills: _lines(_softSkills.text),
      interests: _lines(_interests.text),
      biography: _nullable(_biography.text),
      email: _nullable(_email.text),
      phone: _nullable(_phone.text),
      location: _nullable(_location.text),
      institution: _nullable(_institution.text),
      studyProgram: _nullable(_studyProgram.text),
      academicYear: _nullable(_academicYear.text),
      skills: List<String>.unmodifiable(_skills),
      githubUsername: _nullable(_githubUsername.text),
      avatarAsset: widget.profile.resolvedAvatarAsset,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.studentAccent(widget.profile.studentId);
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Modifier mon portfolio')),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('save-profile-button'),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Enregistrer les modifications'),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: AppColors.lightSurface,
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionBox(
                      title: 'Informations personnelles',
                      icon: Icons.person_outline_rounded,
                      accent: accent,
                      children: [
                        TextFormField(
                          key: const ValueKey('profile-fullname-field'),
                          controller: _fullName,
                          decoration: const InputDecoration(
                            labelText: 'Nom complet *',
                          ),
                          validator: (v) =>
                              ProjectValidation.personName(v, label: 'Le nom'),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-headline-field'),
                          controller: _headline,
                          maxLength: 120,
                          decoration: const InputDecoration(
                            labelText: 'Titre professionnel',
                            hintText: 'Ex. Développeuse web full-stack',
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          key: const ValueKey('profile-objective-field'),
                          controller: _objective,
                          minLines: 1,
                          maxLines: 3,
                          maxLength: 200,
                          decoration: const InputDecoration(
                            labelText: 'Objectif / disponibilité',
                            hintText: 'Ex. Recherche un stage de PFE…',
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          key: const ValueKey('profile-bio-field'),
                          controller: _biography,
                          minLines: 2,
                          maxLines: 5,
                          maxLength: 600,
                          decoration: const InputDecoration(
                            labelText: 'Présentation / Biographie',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-email-field'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Adresse e-mail',
                            hintText: 'nom@exemple.com',
                          ),
                          validator: ProjectValidation.email,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-phone-field'),
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Téléphone',
                            hintText: '+216 …',
                          ),
                          validator: ProjectValidation.phone,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-location-field'),
                          controller: _location,
                          decoration: const InputDecoration(
                            labelText: 'Ville / Localisation',
                          ),
                          validator: (v) =>
                              ProjectValidation.optionalTextWithLetters(
                                v,
                                label: 'La localisation',
                              ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-linkedin-field'),
                          controller: _linkedin,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'LinkedIn',
                            hintText: 'linkedin.com/in/…',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionBox(
                      title: 'Parcours académique & GitHub',
                      icon: Icons.school_outlined,
                      accent: accent,
                      children: [
                        TextFormField(
                          key: const ValueKey('profile-program-field'),
                          controller: _studyProgram,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Formation et spécialité',
                          ),
                          validator: (v) =>
                              ProjectValidation.optionalTextWithLetters(
                                v,
                                label: 'La formation',
                                maxLength: 180,
                              ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-institution-field'),
                          controller: _institution,
                          decoration: const InputDecoration(
                            labelText: 'Établissement',
                          ),
                          validator: (v) =>
                              ProjectValidation.optionalTextWithLetters(
                                v,
                                label: 'L’établissement',
                                maxLength: 160,
                              ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-year-field'),
                          controller: _academicYear,
                          decoration: const InputDecoration(
                            labelText: 'Période universitaire',
                            hintText: 'Ex. 2024–2027',
                          ),
                          validator: ProjectValidation.academicYear,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('profile-github-field'),
                          controller: _githubUsername,
                          decoration: const InputDecoration(
                            labelText: 'Nom d’utilisateur GitHub',
                            prefixText: '@',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionBox(
                      title: 'Compétences',
                      icon: Icons.auto_awesome_mosaic_outlined,
                      accent: accent,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Catégorie',
                          ),
                          items: _skillCategories
                              .map(
                                (cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(cat),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedCategory = value);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey('profile-skill-input'),
                                controller: _skillInput,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _addSkill(),
                                decoration: const InputDecoration(
                                  labelText: 'Nouvelle compétence',
                                  hintText: 'Ex. Flutter, Docker, SQL…',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              key: const ValueKey('add-skill-button'),
                              tooltip: 'Ajouter la compétence',
                              onPressed: _addSkill,
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                        if (_skillError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _skillError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (_skills.isEmpty)
                          Text(
                            'Aucune compétence ajoutée pour le moment.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.palette.textSecondary,
                                ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _skills
                                .map(
                                  (skill) => InputChip(
                                    label: Text(skill),
                                    onDeleted: () => _removeSkill(skill),
                                  ),
                                )
                                .toList(),
                          ),
                        const SizedBox(height: 18),
                        _LinesField(
                          fieldKey: const ValueKey(
                            'profile-skill-levels-field',
                          ),
                          controller: _skillLevels,
                          label: 'Compétences phares et niveau (0 à 100)',
                          hint: 'Flutter : 70\nSQL Server : 85',
                          validator: _validateSkillLevels,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionBox(
                      title: 'Parcours',
                      icon: Icons.timeline_rounded,
                      accent: accent,
                      children: [
                        _EntryList(
                          label: 'Formation',
                          entries: _education,
                          accent: accent,
                          onAdd: () =>
                              _addOrEditEntry(_education, 'Ajouter un diplôme'),
                          onEdit: (i) => _addOrEditEntry(
                            _education,
                            'Modifier le diplôme',
                            i,
                          ),
                          onDelete: (i) =>
                              setState(() => _education.removeAt(i)),
                        ),
                        const SizedBox(height: 16),
                        _EntryList(
                          label: 'Expériences et stages',
                          entries: _experiences,
                          accent: accent,
                          onAdd: () => _addOrEditEntry(
                            _experiences,
                            'Ajouter une expérience',
                          ),
                          onEdit: (i) => _addOrEditEntry(
                            _experiences,
                            'Modifier l’expérience',
                            i,
                          ),
                          onDelete: (i) =>
                              setState(() => _experiences.removeAt(i)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionBox(
                      title: 'Langues, certifications et activités',
                      icon: Icons.emoji_events_outlined,
                      accent: accent,
                      children: [
                        _LinesField(
                          fieldKey: const ValueKey('profile-languages-field'),
                          controller: _languages,
                          label: 'Langues (une par ligne)',
                          hint: 'Français – courant\nAnglais – B2',
                        ),
                        const SizedBox(height: 14),
                        _LinesField(
                          fieldKey: const ValueKey(
                            'profile-certifications-field',
                          ),
                          controller: _certifications,
                          label: 'Certifications et formations en ligne',
                          hint: 'Ex. Cisco – Introduction to Cybersecurity',
                        ),
                        const SizedBox(height: 14),
                        _LinesField(
                          fieldKey: const ValueKey('profile-activities-field'),
                          controller: _activities,
                          label: 'Clubs, hackathons, vie associative',
                          hint: 'Ex. Membre du club IEEE',
                        ),
                        const SizedBox(height: 14),
                        _LinesField(
                          fieldKey: const ValueKey('profile-soft-skills-field'),
                          controller: _softSkills,
                          label: 'Qualités (soft skills)',
                          hint: 'Ex. Travail en équipe',
                        ),
                        const SizedBox(height: 14),
                        _LinesField(
                          fieldKey: const ValueKey('profile-interests-field'),
                          controller: _interests,
                          label: 'Centres d’intérêt',
                          hint: 'Ex. Intelligence artificielle',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  const _SectionBox({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// Champ texte multiligne : un élément par ligne.
class _LinesField extends StatelessWidget {
  const _LinesField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.hint,
    this.validator,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String hint;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      minLines: 2,
      maxLines: 6,
      keyboardType: TextInputType.multiline,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: 'Un élément par ligne',
        alignLabelWithHint: true,
      ),
    );
  }
}

/// Liste modifiable de lignes du parcours (formation ou expériences).
class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.label,
    required this.entries,
    required this.accent,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final String label;
  final List<ProfileEntry> entries;
  final Color accent;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Ajouter'),
              style: TextButton.styleFrom(foregroundColor: accent),
            ),
          ],
        ),
        if (entries.isEmpty)
          Text(
            'Aucun élément pour le moment.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.palette.textSecondary),
          ),
        for (var i = 0; i < entries.length; i++)
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
            title: Text(entries[i].title),
            subtitle: Text(
              [
                entries[i].organization,
                entries[i].period,
              ].where((part) => part.isNotEmpty).join(' · '),
            ),
            onTap: () => onEdit(i),
            trailing: IconButton(
              tooltip: 'Supprimer',
              onPressed: () => onDelete(i),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
            ),
          ),
      ],
    );
  }
}

/// Formulaire affiché dans un showModalBottomSheet pour une ligne du parcours.
class _EntrySheet extends StatefulWidget {
  const _EntrySheet({required this.title, this.entry});

  final String title;
  final ProfileEntry? entry;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  final _sheetFormKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _organization;
  late final TextEditingController _period;
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.entry?.title ?? '');
    _organization = TextEditingController(
      text: widget.entry?.organization ?? '',
    );
    _period = TextEditingController(text: widget.entry?.period ?? '');
    _description = TextEditingController(text: widget.entry?.description ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _organization.dispose();
    _period.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_sheetFormKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      ProfileEntry(
        title: _title.text.trim(),
        organization: _organization.text.trim(),
        period: _period.text.trim(),
        description: _description.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _sheetFormKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('entry-title-field'),
                controller: _title,
                decoration: const InputDecoration(labelText: 'Intitulé *'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'L’intitulé est obligatoire.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _organization,
                decoration: const InputDecoration(
                  labelText: 'Établissement / entreprise',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _period,
                decoration: const InputDecoration(
                  labelText: 'Période',
                  hintText: 'Ex. Juillet 2026',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey('entry-save-button'),
                onPressed: _submit,
                child: const Text('Valider'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
