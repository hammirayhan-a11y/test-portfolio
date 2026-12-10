import 'profile_entry.dart';

class StudentProfile {
  static const String rayhanId = 'rayhan';
  static const String rayenId = 'rayen';
  static const String rayhanAvatarAsset = 'assets/images/avatars/rayhanAV.jpg';
  static const String rayenAvatarAsset = 'assets/images/avatars/rayenAV.jpg';

  const StudentProfile({
    required this.studentId,
    this.fullName,
    this.headline,
    this.objective,
    this.biography,
    this.email,
    this.phone,
    this.location,
    this.linkedinUrl,
    this.institution,
    this.studyProgram,
    this.academicYear,
    this.skills = const [],
    this.skillLevels = const [],
    this.languages = const [],
    this.education = const [],
    this.experiences = const [],
    this.certifications = const [],
    this.activities = const [],
    this.softSkills = const [],
    this.interests = const [],
    this.githubUsername,
    this.avatarAsset,
  });

  final String studentId;
  final String? fullName;

  /// Titre professionnel, ex. « Développeuse web full-stack ».
  final String? headline;

  /// Objectif : stage recherché, disponibilité…
  final String? objective;
  final String? biography;
  final String? email;
  final String? phone;
  final String? location;
  final String? linkedinUrl;
  final String? institution;
  final String? studyProgram;
  final String? academicYear;
  final List<String> skills;
  final List<SkillLevel> skillLevels;
  final List<String> languages;
  final List<ProfileEntry> education;
  final List<ProfileEntry> experiences;
  final List<String> certifications;

  /// Clubs, hackathons, vie associative.
  final List<String> activities;
  final List<String> softSkills;
  final List<String> interests;
  final String? githubUsername;
  final String? avatarAsset;

  String get resolvedAvatarAsset {
    if (avatarAsset != null && avatarAsset!.trim().isNotEmpty) {
      return avatarAsset!;
    }
    switch (studentId) {
      case rayhanId:
        return rayhanAvatarAsset;
      case rayenId:
        return rayenAvatarAsset;
      default:
        return rayhanAvatarAsset;
    }
  }

  StudentProfile copyWith({
    String? fullName,
    String? biography,
    String? email,
    String? phone,
    String? location,
    String? institution,
    String? studyProgram,
    String? academicYear,
    List<String>? skills,
    String? githubUsername,
    String? avatarAsset,
    bool clearBiography = false,
    bool clearEmail = false,
    bool clearPhone = false,
    bool clearLocation = false,
    bool clearInstitution = false,
    bool clearStudyProgram = false,
    bool clearAcademicYear = false,
    bool clearGithubUsername = false,
  }) {
    return StudentProfile(
      studentId: studentId,
      fullName: fullName ?? this.fullName,
      headline: headline,
      objective: objective,
      biography: clearBiography ? null : (biography ?? this.biography),
      email: clearEmail ? null : (email ?? this.email),
      phone: clearPhone ? null : (phone ?? this.phone),
      location: clearLocation ? null : (location ?? this.location),
      linkedinUrl: linkedinUrl,
      institution: clearInstitution ? null : (institution ?? this.institution),
      studyProgram: clearStudyProgram
          ? null
          : (studyProgram ?? this.studyProgram),
      academicYear: clearAcademicYear
          ? null
          : (academicYear ?? this.academicYear),
      skills: skills ?? this.skills,
      skillLevels: skillLevels,
      languages: languages,
      education: education,
      experiences: experiences,
      certifications: certifications,
      activities: activities,
      softSkills: softSkills,
      interests: interests,
      githubUsername: clearGithubUsername
          ? null
          : (githubUsername ?? this.githubUsername),
      avatarAsset: avatarAsset ?? this.avatarAsset,
    );
  }

  /// Lit un profil enregistré. Un champ absent du JSON (profil enregistré
  /// avant l'ajout de ce champ) reprend la valeur de [fallback].
  factory StudentProfile.fromJson(
    Map<String, dynamic> json, {
    StudentProfile? fallback,
  }) {
    String? text(String key, String? defaultValue) =>
        json.containsKey(key) ? json[key] as String? : defaultValue;
    List<String> strings(String key, List<String>? defaultValue) =>
        json.containsKey(key)
        ? List<String>.from(json[key] as List? ?? const [])
        : (defaultValue ?? const []);
    List<ProfileEntry> entries(String key, List<ProfileEntry>? defaultValue) =>
        json.containsKey(key)
        ? (json[key] as List? ?? const [])
              .whereType<Map>()
              .map((e) => ProfileEntry.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : (defaultValue ?? const []);

    return StudentProfile(
      studentId: json['studentId'] as String,
      fullName: json['fullName'] as String?,
      headline: text('headline', fallback?.headline),
      objective: text('objective', fallback?.objective),
      biography: json['biography'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      location: json['location'] as String?,
      linkedinUrl: text('linkedinUrl', fallback?.linkedinUrl),
      institution: json['institution'] as String?,
      studyProgram: json['studyProgram'] as String?,
      academicYear: json['academicYear'] as String?,
      skills: List<String>.from(json['skills'] as List? ?? const []),
      skillLevels: json.containsKey('skillLevels')
          ? (json['skillLevels'] as List? ?? const [])
                .whereType<Map>()
                .map((e) => SkillLevel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : (fallback?.skillLevels ?? const []),
      languages: strings('languages', fallback?.languages),
      education: entries('education', fallback?.education),
      experiences: entries('experiences', fallback?.experiences),
      certifications: strings('certifications', fallback?.certifications),
      activities: strings('activities', fallback?.activities),
      softSkills: strings('softSkills', fallback?.softSkills),
      interests: strings('interests', fallback?.interests),
      githubUsername: json['githubUsername'] as String?,
      avatarAsset: json['avatarAsset'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'studentId': studentId,
      'fullName': fullName,
      'headline': headline,
      'objective': objective,
      'biography': biography,
      'email': email,
      'phone': phone,
      'location': location,
      'linkedinUrl': linkedinUrl,
      'institution': institution,
      'studyProgram': studyProgram,
      'academicYear': academicYear,
      'skills': skills,
      'skillLevels': skillLevels.map((s) => s.toJson()).toList(),
      'languages': languages,
      'education': education.map((e) => e.toJson()).toList(),
      'experiences': experiences.map((e) => e.toJson()).toList(),
      'certifications': certifications,
      'activities': activities,
      'softSkills': softSkills,
      'interests': interests,
      'githubUsername': githubUsername,
      'avatarAsset': avatarAsset,
    };
  }
}
