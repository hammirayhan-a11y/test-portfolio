class StudentProfile {
  static const String rayhanId = 'rayhan';
  static const String rayenId = 'rayen';
  static const String rayhanAvatarAsset = 'assets/images/avatars/rayhanAV.jpg';
  static const String rayenAvatarAsset = 'assets/images/avatars/rayenAV.jpg';

  const StudentProfile({
    required this.studentId,
    this.fullName,
    this.biography,
    this.email,
    this.phone,
    this.location,
    this.institution,
    this.studyProgram,
    this.academicYear,
    this.skills = const [],
    this.githubUsername,
    this.avatarAsset,
  });

  final String studentId;
  final String? fullName;
  final String? biography;
  final String? email;
  final String? phone;
  final String? location;
  final String? institution;
  final String? studyProgram;
  final String? academicYear;
  final List<String> skills;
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
      biography: clearBiography ? null : (biography ?? this.biography),
      email: clearEmail ? null : (email ?? this.email),
      phone: clearPhone ? null : (phone ?? this.phone),
      location: clearLocation ? null : (location ?? this.location),
      institution: clearInstitution ? null : (institution ?? this.institution),
      studyProgram: clearStudyProgram
          ? null
          : (studyProgram ?? this.studyProgram),
      academicYear: clearAcademicYear
          ? null
          : (academicYear ?? this.academicYear),
      skills: skills ?? this.skills,
      githubUsername: clearGithubUsername
          ? null
          : (githubUsername ?? this.githubUsername),
      avatarAsset: avatarAsset ?? this.avatarAsset,
    );
  }

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    final studentId = json['studentId'] as String;
    return StudentProfile(
      studentId: studentId,
      fullName: json['fullName'] as String?,
      biography: json['biography'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      location: json['location'] as String?,
      institution: json['institution'] as String?,
      studyProgram: json['studyProgram'] as String?,
      academicYear: json['academicYear'] as String?,
      skills: List<String>.from(json['skills'] as List? ?? const []),
      githubUsername: json['githubUsername'] as String?,
      avatarAsset: json['avatarAsset'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'studentId': studentId,
      'fullName': fullName,
      'biography': biography,
      'email': email,
      'phone': phone,
      'location': location,
      'institution': institution,
      'studyProgram': studyProgram,
      'academicYear': academicYear,
      'skills': skills,
      'githubUsername': githubUsername,
      'avatarAsset': avatarAsset,
    };
  }
}
