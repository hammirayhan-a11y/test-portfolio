/// Une ligne du parcours : une expérience (stage) ou un diplôme.
class ProfileEntry {
  const ProfileEntry({
    required this.title,
    this.organization = '',
    this.period = '',
    this.description = '',
  });

  final String title;
  final String organization;
  final String period;
  final String description;

  factory ProfileEntry.fromJson(Map<String, dynamic> json) {
    return ProfileEntry(
      title: json['title'] as String? ?? '',
      organization: json['organization'] as String? ?? '',
      period: json['period'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'organization': organization,
      'period': period,
      'description': description,
    };
  }
}

/// Une compétence mise en avant avec son niveau (0 à 100 %).
class SkillLevel {
  const SkillLevel({required this.name, required this.level});

  final String name;
  final int level;

  factory SkillLevel.fromJson(Map<String, dynamic> json) {
    return SkillLevel(
      name: json['name'] as String? ?? '',
      level: (json['level'] as int? ?? 0).clamp(0, 100),
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'level': level};
}
