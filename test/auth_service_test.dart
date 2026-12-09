import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:my_portfolio/services/auth_service.dart';

void main() {
  const auth = AuthService(iterations: 100);
  const rayhanPassword = 'RayhanHorse#42';
  const rayenPassword = 'RayenFalcon#99';

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test(
    'un premier lancement indique que les comptes restent à configurer',
    () async {
      expect(await auth.isSetupComplete, isFalse);
      expect(await auth.configuredStudentIds(), isEmpty);
    },
  );

  test('connexion correcte restaure une session persistante', () async {
    await _createBoth(auth, rayhanPassword, rayenPassword);
    expect(
      await auth.loginWithStudent(
        studentId: 'rayhan',
        password: rayhanPassword,
      ),
      'rayhan',
    );
    expect(await auth.restoreSession(), 'rayhan');
    expect(await auth.isSetupComplete, isTrue);
  });

  test('refuse que les deux comptes partagent le même mot de passe', () async {
    await auth.createAccount(
      studentId: 'rayhan',
      username: 'rayhan_user',
      password: rayhanPassword,
    );
    await expectLater(
      auth.createAccount(
        studentId: 'rayen',
        username: 'rayen_user',
        password: rayhanPassword,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test(
    'sélectionner Rayhan refuse le mot de passe de Rayen et vice versa',
    () async {
      await _createBoth(auth, rayhanPassword, rayenPassword);
      await expectLater(
        auth.loginWithStudent(studentId: 'rayhan', password: rayenPassword),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        auth.loginWithStudent(studentId: 'rayen', password: rayhanPassword),
        throwsA(isA<AuthException>()),
      );
    },
  );

  test('refuse un mauvais mot de passe et un nom inconnu', () async {
    await auth.createAccount(
      studentId: 'rayhan',
      username: 'rayhan_user',
      password: rayhanPassword,
    );
    await expectLater(
      auth.login(username: 'rayhan_user', password: 'WrongPassword#1'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      auth.login(username: 'unknown', password: rayhanPassword),
      throwsA(isA<AuthException>()),
    );
  });

  test(
    'les noms d’utilisateur sont uniques sans tenir compte de la casse',
    () async {
      await auth.createAccount(
        studentId: 'rayhan',
        username: 'Etudiant',
        password: rayhanPassword,
      );
      await expectLater(
        auth.createAccount(
          studentId: 'rayen',
          username: 'ETUDIANT',
          password: rayenPassword,
        ),
        throwsA(isA<AuthException>()),
      );
    },
  );

  test('stocke un sel et un hash, jamais le mot de passe brut', () async {
    await auth.createAccount(
      studentId: 'rayhan',
      username: 'rayhan_user',
      password: rayhanPassword,
    );
    final prefs = SharedPreferencesAsync();
    final stored = (await prefs.getString('local_auth_account_rayhan'))!;
    final account = jsonDecode(stored) as Map<String, dynamic>;
    expect(account.containsKey('salt'), isTrue);
    expect(account.containsKey('passwordHash'), isTrue);
    expect(stored.contains(rayhanPassword), isFalse);
    expect(account['passwordHash'], isNot(account['salt']));
  });

  test('changement de mot de passe isolé par étudiant', () async {
    await _createBoth(auth, rayhanPassword, rayenPassword);

    // Refuse si identique au mot de passe de l'autre étudiant
    await expectLater(
      auth.changePassword(
        studentId: 'rayhan',
        currentPassword: rayhanPassword,
        newPassword: rayenPassword,
      ),
      throwsA(isA<AuthException>()),
    );

    const newRayhanPass = 'RayhanStudio#2026';
    await auth.changePassword(
      studentId: 'rayhan',
      currentPassword: rayhanPassword,
      newPassword: newRayhanPass,
    );

    expect(
      await auth.loginWithStudent(studentId: 'rayhan', password: newRayhanPass),
      'rayhan',
    );
    // Le compte de Rayen reste inchangé
    expect(
      await auth.loginWithStudent(studentId: 'rayen', password: rayenPassword),
      'rayen',
    );
  });

  test(
    'réinitialisation locale contrôlée par compte sans affecter l’autre',
    () async {
      await _createBoth(auth, rayhanPassword, rayenPassword);

      await expectLater(
        auth.resetLocalPassword(
          studentId: 'rayhan',
          identityConfirmation: 'Rayen Chabbouh',
          newPassword: 'ResetPass#77',
        ),
        throwsA(isA<AuthException>()),
      );

      await auth.resetLocalPassword(
        studentId: 'rayhan',
        identityConfirmation: 'Rayhan Hammi',
        newPassword: 'ResetPass#77',
      );

      expect(
        await auth.loginWithStudent(
          studentId: 'rayhan',
          password: 'ResetPass#77',
        ),
        'rayhan',
      );
      expect(
        await auth.loginWithStudent(
          studentId: 'rayen',
          password: rayenPassword,
        ),
        'rayen',
      );
    },
  );

  test('déconnexion efface la session mais conserve les comptes', () async {
    await auth.createAccount(
      studentId: 'rayhan',
      username: 'rayhan_user',
      password: rayhanPassword,
    );
    await auth.loginWithStudent(studentId: 'rayhan', password: rayhanPassword);
    await auth.logout();
    expect(await auth.restoreSession(), isNull);
    expect(await auth.configuredStudentIds(), contains('rayhan'));
  });
}

Future<void> _createBoth(
  AuthService auth,
  String rayhanPassword,
  String rayenPassword,
) async {
  await auth.createAccount(
    studentId: 'rayhan',
    username: 'rayhan_user',
    password: rayhanPassword,
  );
  await auth.createAccount(
    studentId: 'rayen',
    username: 'rayen_user',
    password: rayenPassword,
  );
}
