import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/student_data.dart';
import '../models/personal_project.dart';
import '../models/student_profile.dart';

/// Centralise la persistance locale via [SharedPreferencesAsync] avec séparation
/// stricte des données par identifiant étudiant.
class LocalStorageService {
  const LocalStorageService({SharedPreferencesAsync? preferences})
    : _providedPreferences = preferences;

  static const String _legacyProjectsKey = 'personal_projects';
  static const String _legacyWebProjectsKey = 'flutter.personal_projects';
  static const String _projectsKeyPrefix = 'personal_projects_';
  static const String _profileKeyPrefix = 'student_profile_';

  final SharedPreferencesAsync? _providedPreferences;

  SharedPreferencesAsync get _preferences =>
      _providedPreferences ?? SharedPreferencesAsync();

  String _projectsKey(String studentId) => '$_projectsKeyPrefix$studentId';
  String _profileKey(String studentId) => '$_profileKeyPrefix$studentId';

  /// Retourne le profil personnalisé de [studentId] ou le profil par défaut.
  Future<StudentProfile?> getProfile(String studentId) async {
    final fallback = StudentData.defaultProfileFor(studentId);
    try {
      final raw = await _preferences.getString(_profileKey(studentId));
      if (raw == null || raw.isEmpty) {
        return fallback;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Le profil enregistré est invalide.');
      }
      final parsed = StudentProfile.fromJson(
        Map<String, dynamic>.from(decoded),
        fallback: fallback,
      );
      if (parsed.studentId != studentId) {
        throw LocalStorageException(
          'Incohérence de propriétaire pour le profil $studentId.',
        );
      }
      return parsed.copyWith(
        avatarAsset: fallback?.avatarAsset ?? parsed.resolvedAvatarAsset,
      );
    } on LocalStorageException {
      rethrow;
    } catch (error) {
      throw LocalStorageException(
        'Impossible de lire le profil enregistré.',
        error,
      );
    }
  }

  /// Enregistre les informations du profil dans la clé propre à son propriétaire.
  Future<void> saveProfile(StudentProfile profile) async {
    try {
      final fallback = StudentData.defaultProfileFor(profile.studentId);
      final normalized = profile.copyWith(
        avatarAsset: fallback?.avatarAsset ?? profile.resolvedAvatarAsset,
      );
      await _preferences.setString(
        _profileKey(profile.studentId),
        jsonEncode(normalized.toJson()),
      );
    } on LocalStorageException {
      rethrow;
    } catch (error) {
      throw LocalStorageException('Impossible d’enregistrer le profil.', error);
    }
  }

  /// Retourne uniquement les projets appartenant à [studentId].
  /// Assure également la compatibilité ascendante avec l'ancienne clé globale.
  Future<List<PersonalProject>> getProjects(String studentId) async {
    final projects = await _loadStudentProjects(studentId);
    final legacyProjects = await _loadLegacyProjectsFor(studentId);
    if (legacyProjects.isEmpty) {
      return List.unmodifiable(projects);
    }

    final existingIds = projects.map((project) => project.id).toSet();
    final merged = [
      ...projects,
      ...legacyProjects.where((project) => !existingIds.contains(project.id)),
    ];
    if (merged.length != projects.length) {
      await _saveStudentProjects(studentId, merged);
    }
    return List.unmodifiable(merged);
  }

  /// Ajoute un projet dans l'espace de son propriétaire, sans doublon d'identifiant.
  Future<void> addProject(PersonalProject project) async {
    final ownProjects = await getProjects(project.studentId);
    final otherProjects = await _loadAllOtherProjects(project.studentId);

    final alreadyExists =
        ownProjects.any((saved) => saved.id == project.id) ||
        otherProjects.any((saved) => saved.id == project.id);

    if (alreadyExists) {
      throw LocalStorageException(
        'Un projet avec l’identifiant ${project.id} existe déjà.',
      );
    }

    final updated = [...ownProjects, project];
    await _saveStudentProjects(project.studentId, updated);
  }

  /// Remplace le projet correspondant à la fois à son ID et à son propriétaire.
  Future<void> updateProject(PersonalProject project) async {
    final ownProjects = List<PersonalProject>.from(
      await getProjects(project.studentId),
    );
    final index = ownProjects.indexWhere(
      (saved) => saved.id == project.id && saved.studentId == project.studentId,
    );

    if (index == -1) {
      throw LocalStorageException(
        'Projet ${project.id} introuvable pour ${project.studentId}.',
      );
    }

    ownProjects[index] = project;
    await _saveStudentProjects(project.studentId, ownProjects);
  }

  /// Supprime le projet seulement si son ID et son propriétaire correspondent.
  /// Ne modifie jamais les projets de l'autre étudiant.
  Future<bool> deleteProject(String projectId, String studentId) async {
    final ownProjects = List<PersonalProject>.from(
      await getProjects(studentId),
    );
    final index = ownProjects.indexWhere(
      (project) => project.id == projectId && project.studentId == studentId,
    );

    if (index == -1) {
      return false;
    }

    ownProjects.removeAt(index);
    await _saveStudentProjects(studentId, ownProjects);
    await _removeFromLegacyIfPresent(projectId, studentId);
    return true;
  }

  /// Efface le profil et les projets enregistrés de [studentId] : son
  /// portfolio revient aux données de départ. L'autre étudiant n'est pas touché.
  Future<void> resetStudentData(String studentId) async {
    try {
      await _preferences.remove(_profileKey(studentId));
      await _preferences.remove(_projectsKey(studentId));
    } catch (error) {
      throw LocalStorageException(
        'Impossible de réinitialiser les données.',
        error,
      );
    }
  }

  Future<List<PersonalProject>> _loadStudentProjects(String studentId) async {
    try {
      final jsonString = await _preferences.getString(_projectsKey(studentId));
      if (jsonString == null) {
        // Rien d'enregistré pour l'instant : on affiche les projets du CV.
        return List.of(StudentData.defaultProjectsFor(studentId));
      }
      if (jsonString.isEmpty) {
        return [];
      }
      return _decodeProjects(jsonString)
          .where((project) => project.studentId == studentId)
          .toList();
    } on LocalStorageException {
      rethrow;
    } catch (error) {
      throw LocalStorageException(
        'Impossible de lire les projets enregistrés.',
        error,
      );
    }
  }

  Future<List<PersonalProject>> _loadLegacyProjectsFor(String studentId) async {
    final result = <PersonalProject>[];
    final seenIds = <String>{};
    for (final key in [_legacyProjectsKey, _legacyWebProjectsKey]) {
      try {
        final jsonString = await _preferences.getString(key);
        if (jsonString == null || jsonString.isEmpty) continue;
        for (final project in _decodeProjects(jsonString)) {
          if (project.studentId == studentId && seenIds.add(project.id)) {
            result.add(project);
          }
        }
      } catch (_) {
        // Ignore unreadable legacy entries.
      }
    }
    return result;
  }

  Future<List<PersonalProject>> _loadAllOtherProjects(String studentId) async {
    final others = <PersonalProject>[];
    for (final profile in StudentData.profiles) {
      if (profile.studentId == studentId) continue;
      others.addAll(await getProjects(profile.studentId));
    }
    return others;
  }

  List<PersonalProject> _decodeProjects(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! List) {
      throw const FormatException('La valeur enregistrée n’est pas une liste.');
    }
    return decoded.map((entry) {
      if (entry is! Map) {
        throw const FormatException('Un projet enregistré est invalide.');
      }
      return PersonalProject.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
  }

  Future<void> _saveStudentProjects(
    String studentId,
    List<PersonalProject> projects,
  ) async {
    try {
      final jsonString = jsonEncode(
        projects.map((project) => project.toJson()).toList(),
      );
      await _preferences.setString(_projectsKey(studentId), jsonString);
    } on LocalStorageException {
      rethrow;
    } catch (error) {
      throw LocalStorageException(
        'Impossible d’enregistrer les projets.',
        error,
      );
    }
  }

  Future<void> _removeFromLegacyIfPresent(
    String projectId,
    String studentId,
  ) async {
    for (final key in [_legacyProjectsKey, _legacyWebProjectsKey]) {
      try {
        final jsonString = await _preferences.getString(key);
        if (jsonString == null || jsonString.isEmpty) continue;
        final legacy = _decodeProjects(jsonString);
        final filtered = legacy
            .where(
              (project) =>
                  !(project.id == projectId && project.studentId == studentId),
            )
            .toList();
        if (filtered.length != legacy.length) {
          await _preferences.setString(
            key,
            jsonEncode(filtered.map((project) => project.toJson()).toList()),
          );
        }
      } catch (_) {
        // Ignore legacy cleanup errors once per-student storage is updated.
      }
    }
  }
}

/// Erreur compréhensible à traiter par la couche appelante.
class LocalStorageException implements Exception {
  const LocalStorageException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() {
    if (cause == null) {
      return message;
    }
    return '$message Cause : $cause';
  }
}
