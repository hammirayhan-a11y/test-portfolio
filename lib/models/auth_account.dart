/// Compte d'authentification local associé à un seul étudiant.
class AuthAccount {
  const AuthAccount({
    required this.studentId,
    required this.username,
    required this.salt,
    required this.passwordHash,
    this.updatedAt,
  });

  final String studentId;
  final String username;
  final String salt;
  final String passwordHash;
  final DateTime? updatedAt;

  factory AuthAccount.fromJson(Map<String, dynamic> json) {
    return AuthAccount(
      studentId: json['studentId'] as String,
      username: json['username'] as String,
      salt: json['salt'] as String,
      passwordHash: json['passwordHash'] as String,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'studentId': studentId,
      'username': username,
      'salt': salt,
      'passwordHash': passwordHash,
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }
}
