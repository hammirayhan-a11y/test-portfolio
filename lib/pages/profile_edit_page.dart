import 'package:flutter/material.dart';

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

  void _save() {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final updated = StudentProfile(
      studentId: widget.profile.studentId,
      fullName: _fullName.text.trim(),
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
