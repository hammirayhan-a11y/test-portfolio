import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:my_portfolio/data/student_data.dart';
import 'package:my_portfolio/main.dart';
import 'package:my_portfolio/models/personal_project.dart';
import 'package:my_portfolio/pages/project_form_page.dart';
import 'package:my_portfolio/services/auth_service.dart';
import 'package:my_portfolio/services/local_storage_service.dart';
import 'package:my_portfolio/theme/app_theme.dart';

void main() {
  const rayhanPass = 'RayhanPass#1';
  const rayenPass = 'RayenPass#2';

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets(
    'premier lancement configure deux comptes indépendants avec mots de passe distincts',
    (tester) async {
      await tester.pumpWidget(
        const MyApp(authService: AuthService(iterations: 100)),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('setup-rayhan_username')),
        findsOneWidget,
      );
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.light,
      );
      expect(find.text('Rayhan Hammi'), findsOneWidget);
      expect(find.text('Rayen Chabbouh'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('theme-mode-button')));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
      await tester.tap(find.byKey(const ValueKey('theme-mode-button')));
      await tester.pumpAndSettle();

      // Vérifie que deux mots de passe identiques sont refusés
      for (final id in ['rayhan', 'rayen']) {
        await tester.enterText(
          find.byKey(ValueKey('setup-${id}_username')),
          '${id}_login',
        );
        await tester.enterText(
          find.byKey(ValueKey('setup-${id}_password')),
          rayhanPass,
        );
        await tester.enterText(
          find.byKey(ValueKey('setup-${id}_confirm')),
          rayhanPass,
        );
      }
      final createAccounts = find.byKey(
        const ValueKey('create-accounts-button'),
      );
      await tester.ensureVisible(createAccounts);
      await tester.tap(createAccounts);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-error')), findsOneWidget);

      // Corrige le mot de passe de Rayen pour qu'il soit distinct
      await tester.enterText(
        find.byKey(const ValueKey('setup-rayen_password')),
        rayenPass,
      );
      await tester.enterText(
        find.byKey(const ValueKey('setup-rayen_confirm')),
        rayenPass,
      );
      await tester.ensureVisible(createAccounts);
      await tester.tap(createAccounts);
      await tester.pumpAndSettle();

      // Arrive sur LoginPage avec sélection par avatar
      expect(find.byKey(const ValueKey('login-select-rayhan')), findsOneWidget);
      expect(find.byKey(const ValueKey('login-select-rayen')), findsOneWidget);

      // Accès à l'accueil binôme puis retour en sélectionnant Rayen
      final discoverButton = find.byKey(
        const ValueKey('discover-portfolios-button'),
      );
      await tester.ensureVisible(discoverButton);
      await tester.tap(discoverButton);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-card-rayhan')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-card-rayen')), findsOneWidget);

      final rayenCard = find.byKey(const ValueKey('profile-card-rayen'));
      await tester.ensureVisible(rayenCard);
      await tester.tap(rayenCard);
      await tester.pumpAndSettle();

      // Consultation du portfolio de Rayen en lecture seule (sans connexion)
      expect(find.byKey(const ValueKey('read-only-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('edit-profile-button')), findsNothing);
      expect(find.byKey(const ValueKey('logout-button')), findsNothing);

      // Ses projets sont visibles sans bouton d'ajout
      final projectsCard = find.text('Mes projets');
      await tester.ensureVisible(projectsCard);
      await tester.tap(projectsCard);
      await tester.pumpAndSettle();
      expect(find.text('Aucun projet pour le moment'), findsOneWidget);
      expect(find.byKey(const ValueKey('projects-fab')), findsNothing);
      expect(find.byKey(const ValueKey('add-project-button')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('projects-back-button')));
      await tester.pumpAndSettle();

      // « Se connecter » ramène à la connexion avec Rayen sélectionné
      final loginAsRayen = find.byKey(const ValueKey('read-only-login-button'));
      await tester.ensureVisible(loginAsRayen);
      await tester.pumpAndSettle();
      await tester.tap(loginAsRayen);
      await tester.pumpAndSettle();

      // Refuse le mot de passe de Rayhan quand Rayen est sélectionné
      await tester.enterText(
        find.byKey(const ValueKey('login-password-field')),
        rayhanPass,
      );
      await tester.tap(find.byKey(const ValueKey('login-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login-error')), findsOneWidget);

      // Connexion réussie avec le mot de passe de Rayen
      await tester.enterText(
        find.byKey(const ValueKey('login-password-field')),
        rayenPass,
      );
      await tester.tap(find.byKey(const ValueKey('login-button')));
      await tester.pumpAndSettle();
      expect(find.text('Rayen Chabbouh'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('logout-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login-button')), findsOneWidget);
    },
  );

  testWidgets('affiche les champs de projet et exécute le CRUD pour Rayhan', (
    tester,
  ) async {
    await _seedAndLogin('rayhan', rayhanPass, rayenPass);
    await tester.pumpWidget(
      const MyApp(authService: AuthService(iterations: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rayhan Hammi'), findsOneWidget);
    expect(find.text('Rayen Chabbouh'), findsNothing);
    await _openProjectsFromPortfolio(tester);

    await tester.tap(find.byKey(const ValueKey('projects-fab')));
    await tester.pumpAndSettle();
    for (final key in [
      'project-title-field',
      'project-description-field',
      'project-technologies-field',
      'project-url-field',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget);
    }
    expect(
      tester.getSize(find.byType(SingleChildScrollView).last).height,
      greaterThan(100),
    );

    await tester.tap(find.byKey(const ValueKey('save-project-button')));
    await tester.pumpAndSettle();
    expect(find.text('Le titre est obligatoire.'), findsOneWidget);
    expect(find.text('Ajoutez au moins une technologie.'), findsOneWidget);

    await _enter(tester, 'project-category-field');
    await tester.tap(find.text('Développement web').last);
    await tester.pumpAndSettle();

    await _enter(
      tester,
      'project-description-field',
      'Une application mobile pour présenter mes projets.',
    );
    await _enter(
      tester,
      'project-detailed-description-field',
      'Cette réalisation présente mes choix techniques, les étapes de travail et les résultats obtenus.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('project-title-field')),
      'Projet Rayhan',
    );
    await _enter(tester, 'project-technologies-field', 'Flutter');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await _enter(tester, 'project-technologies-field', 'flutter');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Cette technologie est déjà ajoutée.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('technology-chip-flutter')),
      findsOneWidget,
    );
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const ValueKey('project-start-date'))),
      alignment: 0.5,
    );
    await tester.tap(find.byKey(const ValueKey('project-start-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('save-project-button'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Projet Rayhan'), findsOneWidget);
    final storedBeforeEdit = (await const LocalStorageService().getProjects(
      'rayhan',
    )).single;
    expect(storedBeforeEdit.category, 'Développement web');
    expect(storedBeforeEdit.technologies, ['Flutter']);

    // Vérifie la vue détaillée du projet
    final detailsBtn = find.widgetWithText(TextButton, 'Détails');
    await tester.ensureVisible(detailsBtn);
    await tester.tap(detailsBtn);
    await tester.pumpAndSettle();
    expect(find.text('Présentation détaillée'), findsOneWidget);
    Navigator.of(tester.element(find.text('Présentation détaillée'))).pop();
    await tester.pumpAndSettle();

    final editBtn = find.widgetWithText(TextButton, 'Modifier');
    await tester.ensureVisible(editBtn);
    await tester.tap(editBtn);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('project-title-field')),
      'Projet Rayhan modifié',
    );
    final update = find.text('Enregistrer le projet');
    await tester.ensureVisible(update);
    await tester.tap(update);
    await tester.pumpAndSettle();
    expect(find.text('Projet Rayhan modifié'), findsOneWidget);
    final storedAfterEdit = (await const LocalStorageService().getProjects(
      'rayhan',
    )).single;
    expect(storedAfterEdit.id, storedBeforeEdit.id);
    expect(storedAfterEdit.studentId, 'rayhan');
    expect(storedAfterEdit.category, 'Développement web');

    final deleteBtn = find.widgetWithText(TextButton, 'Supprimer');
    await tester.ensureVisible(deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-project')));
    await tester.pumpAndSettle();
    expect(find.text('Votre espace commence ici'), findsOneWidget);
  });

  testWidgets(
    'permet à l’étudiant connecté de modifier et persister son profil',
    (tester) async {
      await _seedAndLogin('rayhan', rayhanPass, rayenPass);
      await tester.pumpWidget(
        const MyApp(authService: AuthService(iterations: 100)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edit-profile-button')));
      await tester.pumpAndSettle();

      await _enter(tester, 'profile-email-field', 'rayhan.hammi@iit.tn');
      await _enter(
        tester,
        'profile-bio-field',
        'Étudiante en GLSI passionnée par le développement mobile Flutter.',
      );

      final saveProfile = find.byKey(const ValueKey('save-profile-button'));
      await tester.tap(saveProfile);
      await tester.pumpAndSettle();

      expect(find.text('rayhan.hammi@iit.tn'), findsOneWidget);
      final persisted = await const LocalStorageService().getProfile('rayhan');
      expect(persisted?.email, 'rayhan.hammi@iit.tn');
    },
  );

  testWidgets('Rayen ouvre le même formulaire avec tous ses champs', (
    tester,
  ) async {
    await _seedAndLogin('rayen', rayhanPass, rayenPass);
    await tester.pumpWidget(
      const MyApp(authService: AuthService(iterations: 100)),
    );
    await tester.pumpAndSettle();
    await _openProjectsFromPortfolio(tester);
    await tester.tap(find.byKey(const ValueKey('projects-fab')));
    await tester.pumpAndSettle();
    for (final key in [
      'project-title-field',
      'project-subtitle-field',
      'project-category-field',
      'project-description-field',
      'project-detailed-description-field',
      'project-technologies-field',
      'project-start-date',
      'project-end-date',
      'project-github-url-field',
      'project-url-field',
      'project-documentation-url-field',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget);
    }
    expect(
      tester.getSize(find.byType(SingleChildScrollView).last).height,
      greaterThan(100),
    );
  });

  testWidgets(
    'un étudiant ne peut pas ouvrir le formulaire du projet de l’autre',
    (tester) async {
      const project = PersonalProject(
        id: 'rayhan-project',
        studentId: 'rayhan',
        title: 'Projet privé de Rayhan',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ProjectFormPage(profile: StudentData.rayen, project: project),
        ),
      );

      expect(find.text('Projet inaccessible'), findsOneWidget);
      expect(find.byKey(const ValueKey('project-title-field')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('save-project-button')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('chaque session ouvre uniquement son profil étudiant', (
    tester,
  ) async {
    await _seedAndLogin('rayhan', rayhanPass, rayenPass);
    await tester.pumpWidget(
      const MyApp(authService: AuthService(iterations: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rayhan Hammi'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-card-rayen')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('logout-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-select-rayen')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('login-password-field')),
      rayenPass,
    );
    await tester.tap(find.byKey(const ValueKey('login-button')));
    await tester.pumpAndSettle();
    expect(find.text('Rayen Chabbouh'), findsOneWidget);
    expect(find.text('Rayhan Hammi'), findsNothing);
  });

  testWidgets(
    'le Drawer ouvre les Paramètres et le thème sombre est appliqué',
    (tester) async {
      await _seedAndLogin('rayhan', rayhanPass, rayenPass);
      await tester.pumpWidget(
        const MyApp(authService: AuthService(iterations: 100)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('open-drawer-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app-drawer')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('drawer-settings')));
      await tester.pumpAndSettle();
      expect(find.text('Paramètres'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('settings-dark-mode')));
      await tester.pumpAndSettle();
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      // Retour au portfolio avec la flèche de l'AppBar (Navigator.pop)
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Rayhan Hammi'), findsOneWidget);
    },
  );
}

Future<void> _seedAndLogin(
  String studentId,
  String rayhanPass,
  String rayenPass,
) async {
  const auth = AuthService(iterations: 100);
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
  await auth.loginWithStudent(
    studentId: studentId,
    password: studentId == 'rayhan' ? rayhanPass : rayenPass,
  );
}

Future<void> _openProjectsFromPortfolio(WidgetTester tester) async {
  final projects = find.text('Mes projets');
  await tester.ensureVisible(projects);
  await tester.tap(projects);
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
