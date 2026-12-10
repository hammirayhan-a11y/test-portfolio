import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:my_portfolio/models/personal_project.dart';
import 'package:my_portfolio/services/local_storage_service.dart';

void main() {
  late LocalStorageService storage;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        // Clés de projets déjà présentes (vides) : ces tests partent d'un
        // portfolio sans les projets de départ tirés des CV.
        InMemorySharedPreferencesAsync.withData({
          'personal_projects_rayhan': '[]',
          'personal_projects_rayen': '[]',
        });
    storage = const LocalStorageService();
  });

  test('renvoie une liste vide si aucun projet n’est enregistré', () async {
    expect(await storage.getProjects('rayhan'), isEmpty);
  });

  test('ajoute et récupère un projet après une nouvelle lecture', () async {
    const project = PersonalProject(
      id: 'project-1',
      studentId: 'rayhan',
      title: 'Portfolio',
      description: 'Projet personnel',
      technologies: ['Flutter', 'Dart'],
    );

    await storage.addProject(project);

    const anotherStorage = LocalStorageService();
    final projects = await anotherStorage.getProjects('rayhan');

    expect(projects, hasLength(1));
    expect(projects.single.toJson(), project.toJson());
  });

  test('modifie un projet existant appartenant au même étudiant', () async {
    const original = PersonalProject(
      id: 'project-1',
      studentId: 'rayhan',
      title: 'Ancien titre',
    );
    const updated = PersonalProject(
      id: 'project-1',
      studentId: 'rayhan',
      title: 'Nouveau titre',
    );

    await storage.addProject(original);
    await storage.updateProject(updated);

    final projects = await storage.getProjects('rayhan');
    expect(projects, hasLength(1));
    expect(projects.single.title, 'Nouveau titre');
  });

  test('supprime un projet existant appartenant au même étudiant', () async {
    const project = PersonalProject(
      id: 'project-1',
      studentId: 'rayhan',
      title: 'Portfolio',
    );
    await storage.addProject(project);

    final deleted = await storage.deleteProject('project-1', 'rayhan');

    expect(deleted, isTrue);
    expect(await storage.getProjects('rayhan'), isEmpty);
  });

  test('refuse un identifiant de projet déjà utilisé', () async {
    const firstProject = PersonalProject(
      id: 'project-1',
      studentId: 'rayhan',
      title: 'Portfolio de Rayhan',
    );
    const duplicateId = PersonalProject(
      id: 'project-1',
      studentId: 'rayen',
      title: 'Portfolio de Rayen',
    );
    await storage.addProject(firstProject);

    await expectLater(
      storage.addProject(duplicateId),
      throwsA(isA<LocalStorageException>()),
    );
    expect(
      (await storage.getProjects('rayhan')).single.title,
      'Portfolio de Rayhan',
    );
    expect(await storage.getProjects('rayen'), isEmpty);
  });

  test(
    'ne modifie pas le projet si le propriétaire ne correspond pas',
    () async {
      const rayhanProject = PersonalProject(
        id: 'project-1',
        studentId: 'rayhan',
        title: 'Portfolio de Rayhan',
      );
      const attemptedUpdate = PersonalProject(
        id: 'project-1',
        studentId: 'rayen',
        title: 'Titre modifié',
      );
      await storage.addProject(rayhanProject);

      await expectLater(
        storage.updateProject(attemptedUpdate),
        throwsA(isA<LocalStorageException>()),
      );
      expect(
        (await storage.getProjects('rayhan')).single.title,
        'Portfolio de Rayhan',
      );
      expect(await storage.getProjects('rayen'), isEmpty);
    },
  );

  test('ne supprime pas le projet d’un autre étudiant', () async {
    const rayhanProject = PersonalProject(
      id: 'project-1',
      studentId: 'rayhan',
      title: 'Portfolio de Rayhan',
    );
    await storage.addProject(rayhanProject);

    final deleted = await storage.deleteProject('project-1', 'rayen');

    expect(deleted, isFalse);
    expect(
      (await storage.getProjects('rayhan')).single.title,
      'Portfolio de Rayhan',
    );
  });

  test(
    'sépare les projets de Rayhan et de Rayen dans des clés distinctes',
    () async {
      const rayhanProject = PersonalProject(
        id: 'project-rayhan',
        studentId: 'rayhan',
        title: 'Projet Rayhan',
      );
      const rayenProject = PersonalProject(
        id: 'project-rayen',
        studentId: 'rayen',
        title: 'Projet Rayen',
      );
      await storage.addProject(rayhanProject);
      await storage.addProject(rayenProject);

      final rayhanProjects = await storage.getProjects('rayhan');
      final rayenProjects = await storage.getProjects('rayen');

      expect(rayhanProjects.map((project) => project.id), ['project-rayhan']);
      expect(rayenProjects.map((project) => project.id), ['project-rayen']);

      final prefs = SharedPreferencesAsync();
      expect(await prefs.getString('personal_projects_rayhan'), isNotNull);
      expect(await prefs.getString('personal_projects_rayen'), isNotNull);
    },
  );

  test('conserve la compatibilité avec les anciens projets stockés', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString(
      'personal_projects',
      jsonEncode([
        {
          'id': 'legacy-1',
          'studentId': 'rayhan',
          'title': 'Ancien projet',
          'description': 'Projet issu du format précédent.',
        },
      ]),
    );

    final rayhanProjects = await storage.getProjects('rayhan');
    expect(rayhanProjects, hasLength(1));
    expect(rayhanProjects.single.id, 'legacy-1');
    expect(await storage.getProjects('rayen'), isEmpty);
  });

  test('persiste et isole les modifications de profil par étudiant', () async {
    final rayhan = (await storage.getProfile('rayhan'))!;
    final updatedRayhan = rayhan.copyWith(
      biography: 'Développeuse passionnée par Flutter et .NET.',
      email: 'rayhan@example.com',
    );
    await storage.saveProfile(updatedRayhan);

    final restoredRayhan = await storage.getProfile('rayhan');
    final untouchedRayen = await storage.getProfile('rayen');

    expect(restoredRayhan!.email, 'rayhan@example.com');
    expect(restoredRayhan.biography, contains('Flutter'));
    expect(untouchedRayen!.email, isNull);
  });
}
