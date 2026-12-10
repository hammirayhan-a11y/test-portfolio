import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/student_data.dart';
import '../models/auth_account.dart';

/// Service d'authentification locale (pédagogique, sans serveur distant).
///
/// Chaque étudiant possède sa propre clé de stockage, son propre sel aléatoire,
/// son empreinte PBKDF2-HMAC-SHA256 et un mot de passe strictement distinct.
class AuthService {
  const AuthService({
    this.iterations = 120000,
    SharedPreferencesAsync? preferences,
  }) : _providedPreferences = preferences;

  /// Nombre d'itérations PBKDF2 (120 000 en production, ajustable en test).
  final int iterations;
  final SharedPreferencesAsync? _providedPreferences;

  static const _legacyAccountsKey = 'local_auth_accounts';
  static const _legacyWebAccountsKey = 'flutter.local_auth_accounts';
  static const _accountKeyPrefix = 'local_auth_account_';
  static const _sessionKey = 'local_auth_session';

  SharedPreferencesAsync get _preferences =>
      _providedPreferences ?? SharedPreferencesAsync();

  Pbkdf2 get _pbkdf2 =>
      Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);

  String _accountKey(String studentId) => '$_accountKeyPrefix$studentId';

  /// Mots de passe de départ des deux comptes (à changer ensuite dans
  /// « Mot de passe »). L'identifiant de connexion est l'id de l'étudiant.
  static const Map<String, String> defaultPasswords = {
    'rayhan': '123456789',
    'rayen': '987654321',
  };

  /// Crée les comptes qui n'existent pas encore, avec les mots de passe de
  /// départ. Appelée au lancement : l'application s'ouvre ainsi directement
  /// sur la page de connexion, sans page de création de compte.
  Future<void> ensureDefaultAccounts() async {
    for (final profile in StudentData.profiles) {
      if (await _readAccount(profile.studentId) != null) continue;
      final password = defaultPasswords[profile.studentId];
      if (password == null) continue;
      await createAccount(
        studentId: profile.studentId,
        username: profile.studentId,
        password: password,
      );
    }
  }

  Future<List<String>> configuredStudentIds() async {
    final accounts = await _readAllAccounts();
    return accounts.map((account) => account.studentId).toList(growable: false);
  }

  Future<bool> get isSetupComplete async {
    final ids = await configuredStudentIds();
    return StudentData.profiles.every(
      (profile) => ids.contains(profile.studentId),
    );
  }

  Future<String?> restoreSession() async {
    final studentId = await _preferences.getString(_sessionKey);
    if (studentId == null ||
        !StudentData.profiles.any(
          (profile) => profile.studentId == studentId,
        ) ||
        !(await configuredStudentIds()).contains(studentId)) {
      await _preferences.remove(_sessionKey);
      return null;
    }
    return studentId;
  }

  Future<String?> studentIdForUsername(String username) async {
    final normalized = username.trim().toLowerCase();
    if (normalized.isEmpty) {
      return null;
    }
    for (final account in await _readAllAccounts()) {
      if (account.username.toLowerCase() == normalized) {
        return account.studentId;
      }
    }
    return null;
  }

  Future<String?> usernameForStudent(String studentId) async {
    final account = await _readAccount(studentId);
    return account?.username;
  }

  /// Crée le compte local d'un étudiant donné.
  Future<void> createAccount({
    required String studentId,
    required String username,
    required String password,
  }) async {
    if (!StudentData.profiles.any(
      (profile) => profile.studentId == studentId,
    )) {
      throw const AuthException('Profil étudiant inconnu.');
    }

    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty) {
      throw const AuthException('Le nom d’utilisateur est obligatoire.');
    }
    _validatePasswordPolicy(password);

    final accounts = await _readAllAccounts();
    if (accounts.any((account) => account.studentId == studentId)) {
      throw const AuthException('Un compte existe déjà pour cet étudiant.');
    }
    if (accounts.any(
      (account) =>
          account.username.toLowerCase() == cleanUsername.toLowerCase(),
    )) {
      throw const AuthException('Ce nom d’utilisateur est déjà utilisé.');
    }

    await _ensurePasswordDistinctFromOthers(
      targetStudentId: studentId,
      candidatePassword: password,
      accounts: accounts,
    );

    final account = await _buildAccount(
      studentId: studentId,
      username: cleanUsername,
      password: password,
    );
    await _writeAccount(account);
  }

  /// Authentifie uniquement le compte correspondant à [studentId].
  Future<String> loginWithStudent({
    required String studentId,
    required String password,
  }) async {
    final account = await _readAccount(studentId);
    if (account == null) {
      throw const AuthException('Ce compte n’est pas encore configuré.');
    }
    final valid = await _verifyPassword(password, account);
    if (!valid) {
      throw const AuthException('Mot de passe incorrect pour ce profil.');
    }

    await _preferences.setString(_sessionKey, account.studentId);
    return account.studentId;
  }

  /// Authentifie par nom d'utilisateur (et éventuellement vérifie [expectedStudentId]).
  Future<String> login({
    required String username,
    required String password,
    String? expectedStudentId,
  }) async {
    final normalized = username.trim().toLowerCase();
    final accounts = await _readAllAccounts();
    final account = accounts
        .where((item) => item.username.toLowerCase() == normalized)
        .firstOrNull;
    if (account == null) {
      throw const AuthException('Nom d’utilisateur ou mot de passe incorrect.');
    }
    if (expectedStudentId != null && account.studentId != expectedStudentId) {
      throw const AuthException(
        'Cet identifiant n’appartient pas au profil sélectionné.',
      );
    }

    final valid = await _verifyPassword(password, account);
    if (!valid) {
      throw const AuthException('Nom d’utilisateur ou mot de passe incorrect.');
    }

    await _preferences.setString(_sessionKey, account.studentId);
    return account.studentId;
  }

  /// Permet à l'étudiant connecté de modifier uniquement son propre mot de passe.
  Future<void> changePassword({
    required String studentId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final account = await _readAccount(studentId);
    if (account == null) {
      throw const AuthException('Compte introuvable.');
    }

    final validCurrent = await _verifyPassword(currentPassword, account);
    if (!validCurrent) {
      throw const AuthException('Le mot de passe actuel est incorrect.');
    }

    _validatePasswordPolicy(newPassword);
    if (currentPassword == newPassword) {
      throw const AuthException(
        'Le nouveau mot de passe doit être différent de l’ancien.',
      );
    }

    final accounts = await _readAllAccounts();
    await _ensurePasswordDistinctFromOthers(
      targetStudentId: studentId,
      candidatePassword: newPassword,
      accounts: accounts,
    );

    final updated = await _buildAccount(
      studentId: studentId,
      username: account.username,
      password: newPassword,
    );
    await _writeAccount(updated);
  }

  /// Réinitialisation locale contrôlée du compte d'un seul étudiant après
  /// vérification de son identité (nom complet ou identifiant du profil).
  Future<void> resetLocalPassword({
    required String studentId,
    required String identityConfirmation,
    required String newPassword,
  }) async {
    final profile = StudentData.defaultProfileFor(studentId);
    final account = await _readAccount(studentId);
    if (profile == null || account == null) {
      throw const AuthException('Compte introuvable pour ce profil.');
    }

    final cleanIdentity = identityConfirmation.trim().toLowerCase();
    final matchesFullName =
        (profile.fullName?.trim().toLowerCase() ?? '') == cleanIdentity;
    final matchesUsername =
        account.username.trim().toLowerCase() == cleanIdentity;
    if (cleanIdentity.isEmpty || (!matchesFullName && !matchesUsername)) {
      throw const AuthException(
        'La vérification d’identité ne correspond pas au compte sélectionné.',
      );
    }

    _validatePasswordPolicy(newPassword);
    final accounts = await _readAllAccounts();
    await _ensurePasswordDistinctFromOthers(
      targetStudentId: studentId,
      candidatePassword: newPassword,
      accounts: accounts,
    );

    final updated = await _buildAccount(
      studentId: studentId,
      username: account.username,
      password: newPassword,
    );
    await _writeAccount(updated);

    final activeSession = await _preferences.getString(_sessionKey);
    if (activeSession == studentId) {
      await _preferences.remove(_sessionKey);
    }
  }

  Future<void> logout() async {
    await _preferences.remove(_sessionKey);
  }

  void _validatePasswordPolicy(String password) {
    if (password.length < 8) {
      throw const AuthException(
        'Le mot de passe doit contenir au moins 8 caractères.',
      );
    }
  }

  Future<void> _ensurePasswordDistinctFromOthers({
    required String targetStudentId,
    required String candidatePassword,
    required List<AuthAccount> accounts,
  }) async {
    for (final other in accounts) {
      if (other.studentId == targetStudentId) continue;
      final sameAsOther = await _verifyPassword(candidatePassword, other);
      if (sameAsOther) {
        throw const AuthException(
          'Les deux comptes doivent utiliser des mots de passe différents.',
        );
      }
    }
  }

  Future<AuthAccount> _buildAccount({
    required String studentId,
    required String username,
    required String password,
  }) async {
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return AuthAccount(
      studentId: studentId,
      username: username,
      salt: base64Encode(salt),
      passwordHash: base64Encode(await key.extractBytes()),
      updatedAt: DateTime.now().toUtc(),
    );
  }

  Future<bool> _verifyPassword(String password, AuthAccount account) async {
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: base64Decode(account.salt),
    );
    final actualHash = await key.extractBytes();
    final expectedHash = base64Decode(account.passwordHash);
    var difference = actualHash.length ^ expectedHash.length;
    for (var i = 0; i < min(actualHash.length, expectedHash.length); i++) {
      difference |= actualHash[i] ^ expectedHash[i];
    }
    return difference == 0;
  }

  Future<AuthAccount?> _readAccount(String studentId) async {
    final raw = await _preferences.getString(_accountKey(studentId));
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const AuthException('Le compte local est illisible.');
      }
      return AuthAccount.fromJson(Map<String, dynamic>.from(decoded));
    }

    // Compatibilité ascendante avec l'ancien stockage dans une seule clé.
    final legacyAccounts = await _readLegacyAccounts();
    final legacy = legacyAccounts
        .where((account) => account.studentId == studentId)
        .firstOrNull;
    if (legacy != null) {
      await _writeAccount(legacy);
    }
    return legacy;
  }

  Future<List<AuthAccount>> _readAllAccounts() async {
    final result = <AuthAccount>[];
    for (final profile in StudentData.profiles) {
      final account = await _readAccount(profile.studentId);
      if (account != null) {
        result.add(account);
      }
    }
    return result;
  }

  Future<List<AuthAccount>> _readLegacyAccounts() async {
    for (final key in [_legacyAccountsKey, _legacyWebAccountsKey]) {
      final raw = await _preferences.getString(key);
      if (raw == null || raw.isEmpty) continue;
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const AuthException('Les comptes locaux sont illisibles.');
      }
      return decoded
          .whereType<Map>()
          .map(
            (entry) => AuthAccount.fromJson(Map<String, dynamic>.from(entry)),
          )
          .toList();
    }
    return [];
  }

  Future<void> _writeAccount(AuthAccount account) async {
    await _preferences.setString(
      _accountKey(account.studentId),
      jsonEncode(account.toJson()),
    );
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}
