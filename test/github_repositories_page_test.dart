import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:my_portfolio/data/student_data.dart';
import 'package:my_portfolio/models/student_profile.dart';
import 'package:my_portfolio/pages/github_repositories_page.dart';
import 'package:my_portfolio/pages/portfolio_page.dart';
import 'package:my_portfolio/services/github_service.dart';

void main() {
  for (final profile in [StudentData.rayhan, StudentData.rayen]) {
    testWidgets(
      'charge le compte de ${profile.fullName} et présente un état vide soigné',
      (tester) async {
        late Uri requestedUri;
        final client = MockClient((request) async {
          requestedUri = request.url;
          return http.Response('[]', 200);
        });
        addTearDown(client.close);

        await tester.pumpWidget(
          MaterialApp(
            home: GithubRepositoriesPage(
              profile: profile,
              service: GithubService(client: client),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(requestedUri.path, '/users/${profile.githubUsername}/repos');
        expect(find.text('Aucun dépôt public pour le moment'), findsOneWidget);
        expect(find.text('@${profile.githubUsername}'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('open-github-profile-button')),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('affiche les champs disponibles du modèle de dépôt', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode([
          {
            'id': 42,
            'name': 'portfolio-mobile',
            'html_url': 'https://github.com/example/portfolio-mobile',
            'description': 'Application de portfolio',
            'language': 'Dart',
            'stargazers_count': 7,
          },
        ]),
        200,
      ),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: GithubRepositoriesPage(
          profile: StudentData.rayhan,
          service: GithubService(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('portfolio-mobile'), findsOneWidget);
    expect(find.text('Application de portfolio'), findsOneWidget);
    expect(find.text('Dart'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Voir sur GitHub'), findsOneWidget);
    expect(find.textContaining('fork'), findsNothing);
  });

  testWidgets('affiche forks et date de mise à jour quand disponibles', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode([
          {
            'id': 99,
            'name': 'studio-app',
            'html_url': 'https://github.com/example/studio-app',
            'description': 'Projet studio',
            'language': 'Dart',
            'stargazers_count': 12,
            'forks_count': 3,
            'updated_at': '2026-10-15T12:00:00Z',
          },
        ]),
        200,
      ),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: GithubRepositoriesPage(
          profile: StudentData.rayen,
          service: GithubService(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('studio-app'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Mis à jour le 15/10/2026'), findsOneWidget);
  });

  testWidgets('permet de réessayer après une erreur HTTP', (tester) async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      if (requestCount == 1) {
        return http.Response('Service Unavailable', 503);
      }
      return http.Response('[]', 200);
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: GithubRepositoriesPage(
          profile: StudentData.rayen,
          service: GithubService(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('github-retry-button')));
    await tester.pumpAndSettle();

    expect(requestCount, 2);
    expect(find.text('Aucun dépôt public pour le moment'), findsOneWidget);
  });

  testWidgets('ouvre la page GitHub depuis le portfolio sélectionné', (
    tester,
  ) async {
    const profileWithoutUsername = StudentProfile(
      studentId: StudentProfile.rayhanId,
      fullName: 'Rayhan Hammi',
    );

    await tester.pumpWidget(
      const MaterialApp(home: PortfolioPage(profile: profileWithoutUsername)),
    );
    await tester.pumpAndSettle();

    final githubCard = find.text('Mes dépôts GitHub');
    await tester.ensureVisible(githubCard);
    await tester.tap(githubCard);
    await tester.pumpAndSettle();

    expect(find.text('Compte GitHub non renseigné'), findsOneWidget);
    expect(find.byKey(const ValueKey('github-back-button')), findsOneWidget);
  });
}
