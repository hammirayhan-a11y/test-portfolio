import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:my_portfolio/main.dart';
import 'package:my_portfolio/models/personal_project.dart';
import 'package:my_portfolio/services/auth_service.dart';
import 'package:my_portfolio/services/local_storage_service.dart';

void main() {
  const auth = AuthService(iterations: 100);
  const storage = LocalStorageService();
  const rayhanPass = 'RayhanPersist#1';
  const rayenPass = 'RayenPersist#2';

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        // Clés de projets déjà présentes (vides) : ces tests partent d'un
        // portfolio sans les projets de départ tirés des CV.
        InMemorySharedPreferencesAsync.withData({
          'personal_projects_rayhan': '[]',
          'personal_projects_rayen': '[]',
        });
  });

  test('service : CREATE, READ, UPDATE, DELETE et séparation persistent après plusieurs déconnexions/reconnexions', () async {
    await auth.createAccount(
      studentId: 'rayhan',
      username: 'rayhan_user',
      password: rayhanPass,
    );
    await auth.createAccount(
      studentId: 'rayen',
      username: 'rayen_user',
      password: rayenPass,
    );

    // 1. Connexion Rayhan + ajout d'un projet
    expect(
      await auth.loginWithStudent(studentId: 'rayhan', password: rayhanPass),
      'rayhan',
    );
    final rayhanProject = PersonalProject(
      id: 'rayhan_proj_1',
      studentId: 'rayhan',
      title: 'Application Flutter IIT',
      description: 'Application mobile étudiante.',
      technologies: const ['Flutter', 'Dart'],
      category: 'Développement mobile',
      shortDescription: 'Application mobile étudiante.',
      detailedDescription: 'Conception complète avec persistance locale via SharedPreferencesAsync.',
      startDate: DateTime(2026, 1, 10),
      status: 'En cours',
    );
    await storage.addProject(rayhanProject);

    // 2. Déconnexion : seule la session est supprimée
    await auth.logout();
    final prefs = SharedPreferencesAsync();
    expect(await prefs.getString('local_auth_session'), isNull);
    expect(await prefs.getString('personal_projects_rayhan'), isNotNull);
    expect(await prefs.getString('local_auth_account_rayhan'), isNotNull);

    // 3. Reconnexion Rayhan + vérification présence + UPDATE
    await auth.loginWithStudent(studentId: 'rayhan', password: rayhanPass);
    var rayhanLoaded = await storage.getProjects('rayhan');
    expect(rayhanLoaded.map((p) => p.title), ['Application Flutter IIT']);

    await storage.updateProject(
      PersonalProject(
        id: rayhanProject.id,
        studentId: 'rayhan',
        title: 'Application Flutter IIT v2',
        description: rayhanProject.description,
        technologies: rayhanProject.technologies,
        category: rayhanProject.category,
        shortDescription: rayhanProject.shortDescription,
        detailedDescription: rayhanProject.detailedDescription,
        startDate: rayhanProject.startDate,
        status: 'Terminé',
        endDate: DateTime(2026, 2, 1),
      ),
    );
    await auth.logout();

    // 4. Connexion Rayen : le projet de Rayhan est absent
    await auth.loginWithStudent(studentId: 'rayen', password: rayenPass);
    expect(await storage.getProjects('rayen'), isEmpty);

    // 5. Ajout d'un projet pour Rayen, déconnexion et reconnexion Rayen
    final rayenProject = PersonalProject(
      id: 'rayen_proj_1',
      studentId: 'rayen',
      title: 'Plateforme BI Cloud',
      description: 'Tableau de bord analytique.',
      technologies: const ['Angular', 'Docker'],
      category: 'Data Science / Business Intelligence',
      shortDescription: 'Tableau de bord analytique.',
      detailedDescription:
          'Pipeline analytique complet avec visualisation et conteneurisation.',
      startDate: DateTime(2026, 1, 15),
      status: 'En cours',
    );
    await storage.addProject(rayenProject);
    await auth.logout();

    await auth.loginWithStudent(studentId: 'rayen', password: rayenPass);
    var rayenLoaded = await storage.getProjects('rayen');
    expect(rayenLoaded.map((p) => p.title), ['Plateforme BI Cloud']);

    // 6. Suppression du projet de Rayen n'affecte jamais celui de Rayhan
    expect(await storage.deleteProject('rayen_proj_1', 'rayen'), isTrue);
    await auth.logout();

    await auth.loginWithStudent(studentId: 'rayen', password: rayenPass);
    expect(await storage.getProjects('rayen'), isEmpty);
    await auth.logout();

    await auth.loginWithStudent(studentId: 'rayhan', password: rayhanPass);
    rayhanLoaded = await storage.getProjects('rayhan');
    expect(rayhanLoaded.map((p) => p.title), ['Application Flutter IIT v2']);
  });

  test(
    'migre aussi les anciens projets stockés avec le préfixe web flutter.',
    () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString(
        'flutter.personal_projects',
        jsonEncode([
          {
            'id': 'web-legacy-1',
            'studentId': 'rayen',
            'title': 'Ancien projet Web',
            'description': 'Sauvegardé avant la migration Async.',
          },
        ]),
      );

      final projects = await storage.getProjects('rayen');
      expect(projects.map((p) => p.id), ['web-legacy-1']);
      expect(await storage.getProjects('rayhan'), isEmpty);
    },
  );

  testWidgets(
    'UI E2E : ajout projet Rayhan -> déconnexion -> redémarrage app -> reconnexion Rayhan -> isolation Rayen -> reconnexion Rayen',
    (tester) async {
      await auth.createAccount(
        studentId: 'rayhan',
        username: 'rayhan_user',
        password: rayhanPass,
      );
      await auth.createAccount(
        studentId: 'rayen',
        username: 'rayen_user',
        password: rayenPass,
      );

      // Lancement initial de l'application
      await tester.pumpWidget(
        const MyApp(authService: AuthService(iterations: 100)),
      );
      await tester.pumpAndSettle();

      // 1. Connexion Rayhan
      await _tapVisible(tester, const ValueKey('login-select-rayhan'));
      await tester.enterText(
        find.byKey(const ValueKey('login-password-field')),
        rayhanPass,
      );
      await _tapVisible(tester, const ValueKey('login-button'));
      expect(find.text('Rayhan Hammi'), findsOneWidget);

      // 2. Ajout d'un projet pour Rayhan via l'UI
      await _createProjectFromPortfolio(
        tester,
        title: 'Projet Persistance Rayhan',
        shortDescription: 'Application mobile Flutter de gestion étudiante.',
        detailedDescription: 'Projet réalisé pour tester la persistance après déconnexion et redémarrage.',
        technology: 'Flutter',
      );
      expect(find.text('Projet Persistance Rayhan'), findsOneWidget);

      // Retour au portfolio puis déconnexion
      await _tapVisible(tester, const ValueKey('projects-back-button'));
      expect(find.text('1 projet'), findsOneWidget);

      await _tapVisible(tester, const ValueKey('logout-button'));
      expect(find.byKey(const ValueKey('login-button')), findsOneWidget);

      // 3. Simulation d'une fermeture complète et redémarrage de l'application
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        const MyApp(authService: AuthService(iterations: 100)),
      );
      await tester.pumpAndSettle();

      // 4. Reconnexion Rayhan et vérification de la présence du projet
      await _tapVisible(tester, const ValueKey('login-select-rayhan'));
      await tester.enterText(
        find.byKey(const ValueKey('login-password-field')),
        rayhanPass,
      );
      await _tapVisible(tester, const ValueKey('login-button'));
      expect(find.text('1 projet'), findsOneWidget);

      await _openProjects(tester);
      expect(find.text('Projet Persistance Rayhan'), findsOneWidget);

      // 5. Déconnexion puis connexion Rayen : absence du projet de Rayhan
      await _tapVisible(tester, const ValueKey('projects-back-button'));
      await _tapVisible(tester, const ValueKey('logout-button'));

      await _tapVisible(tester, const ValueKey('login-select-rayen'));
      await tester.enterText(
        find.byKey(const ValueKey('login-password-field')),
        rayenPass,
      );
      await _tapVisible(tester, const ValueKey('login-button'));
      expect(find.text('Rayen Chabbouh'), findsOneWidget);
      expect(find.text('0 projets'), findsOneWidget);

      // 6. Ajout d'un projet propre à Rayen, déconnexion, redémarrage et reconnexion Rayen
      await _createProjectFromPortfolio(
        tester,
        title: 'Projet Persistance Rayen',
        shortDescription: 'Plateforme Angular de gestion de projets.',
        detailedDescription: 'Projet de Rayen totalement isolé de celui de Rayhan dans SharedPreferencesAsync.',
        technology: 'Angular',
      );
      expect(find.text('Projet Persistance Rayen'), findsOneWidget);
      expect(find.text('Projet Persistance Rayhan'), findsNothing);

      await _tapVisible(tester, const ValueKey('projects-back-button'));
      await _tapVisible(tester, const ValueKey('logout-button'));

      // Second redémarrage complet de l'application
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        const MyApp(authService: AuthService(iterations: 100)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, const ValueKey('login-select-rayen'));
      await tester.enterText(
        find.byKey(const ValueKey('login-password-field')),
        rayenPass,
      );
      await _tapVisible(tester, const ValueKey('login-button'));
      expect(find.text('1 projet'), findsOneWidget);

      await _openProjects(tester);
      expect(find.text('Projet Persistance Rayen'), findsOneWidget);
      expect(find.text('Projet Persistance Rayhan'), findsNothing);
    },
  );
}

Future<void> _tapVisible(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openProjects(WidgetTester tester) async {
  final projectsCard = find.text('Mes projets');
  await tester.ensureVisible(projectsCard);
  await tester.tap(projectsCard);
  await tester.pumpAndSettle();
}

Future<void> _createProjectFromPortfolio(
  WidgetTester tester, {
  required String title,
  required String shortDescription,
  required String detailedDescription,
  required String technology,
}) async {
  await _openProjects(tester);
  await tester.tap(find.byKey(const ValueKey('projects-fab')));
  await tester.pumpAndSettle();

  await _enter(tester, 'project-title-field', title);
  await _enter(tester, 'project-category-field');
  await tester.tap(find.text('Développement web').last);
  await tester.pumpAndSettle();

  await _enter(tester, 'project-description-field', shortDescription);
  await _enter(
    tester,
    'project-detailed-description-field',
    detailedDescription,
  );
  await _enter(tester, 'project-technologies-field', technology);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();

  tester.binding.focusManager.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  final startDateButton = find.byKey(const ValueKey('project-start-date'));
  await tester.ensureVisible(startDateButton);
  await tester.tap(startDateButton);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();

  final saveButton = find.byKey(const ValueKey('save-project-button'));
  await tester.ensureVisible(saveButton);
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, [String? value]) async {
  final field = find.byKey(ValueKey(key));
  await tester.ensureVisible(field);
  if (value == null) {
    await tester.tap(field);
    await tester.pumpAndSettle();
  } else {
    await tester.enterText(field, value);
  }
}
