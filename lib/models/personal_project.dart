class PersonalProject {
  const PersonalProject({
    required this.id,
    required this.studentId,
    required this.title,
    this.description = '',
    this.technologies = const [],
    this.projectUrl,
    this.subtitle = '',
    this.category = 'Autre',
    this.shortDescription = '',
    this.detailedDescription = '',
    this.mainLanguage,
    this.isTeamProject = false,
    this.role,
    this.teamSize = 1,
    this.startDate,
    this.endDate,
    this.status = 'En cours',
    this.githubUrl,
    this.demoUrl,
    this.documentationUrl,
  });

  final String id;
  final String studentId;
  final String title;
  final String description;
  final List<String> technologies;
  final String? projectUrl;
  final String subtitle;
  final String category;
  final String shortDescription;
  final String detailedDescription;
  final String? mainLanguage;
  final bool isTeamProject;
  final String? role;
  final int teamSize;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status;
  final String? githubUrl;
  final String? demoUrl;
  final String? documentationUrl;

  factory PersonalProject.fromJson(Map<String, dynamic> json) {
    return PersonalProject(
      id: json['id'] as String,
      studentId: json['studentId'] as String,
      title: json['title'] as String,
      description:
          json['description'] as String? ??
          json['shortDescription'] as String? ??
          '',
      technologies: List<String>.from(
        json['technologies'] as List? ?? const [],
      ),
      projectUrl: json['projectUrl'] as String?,
      subtitle: json['subtitle'] as String? ?? '',
      category: json['category'] as String? ?? 'Autre',
      shortDescription:
          json['shortDescription'] as String? ??
          json['description'] as String? ??
          '',
      detailedDescription:
          json['detailedDescription'] as String? ??
          json['description'] as String? ??
          '',
      mainLanguage: json['mainLanguage'] as String?,
      isTeamProject: json['isTeamProject'] as bool? ?? false,
      role: json['role'] as String?,
      teamSize: json['teamSize'] as int? ?? 1,
      startDate: DateTime.tryParse(json['startDate'] as String? ?? ''),
      endDate: DateTime.tryParse(json['endDate'] as String? ?? ''),
      status: json['status'] as String? ?? 'En cours',
      githubUrl: json['githubUrl'] as String?,
      demoUrl: json['demoUrl'] as String?,
      documentationUrl: json['documentationUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'studentId': studentId,
      'title': title,
      'description': description,
      'technologies': technologies,
      'projectUrl': projectUrl,
      'subtitle': subtitle,
      'category': category,
      'shortDescription': shortDescription,
      'detailedDescription': detailedDescription,
      'mainLanguage': mainLanguage,
      'isTeamProject': isTeamProject,
      'role': role,
      'teamSize': teamSize,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'status': status,
      'githubUrl': githubUrl,
      'demoUrl': demoUrl,
      'documentationUrl': documentationUrl,
    };
  }
}
