import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:my_portfolio/models/github_repository.dart';
import 'package:my_portfolio/services/github_service.dart';

void main() {
  test(
    'convertit la réponse réussie en dépôts et appelle l’API publique',
    () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'id': 123,
              'name': 'portfolio',
              'html_url': 'https://github.com/example/portfolio',
              'description': 'Mon portfolio',
              'language': 'Dart',
              'stargazers_count': 4,
              'forks_count': 2,
              'updated_at': '2026-11-20T10:00:00Z',
            },
          ]),
          200,
        );
      });
      addTearDown(client.close);
      final service = GithubService(client: client);

      final repositories = await service.getRepositories('exemple');

      expect(requestedUri.host, 'api.github.com');
      expect(requestedUri.path, '/users/exemple/repos');
      expect(requestedUri.queryParameters['type'], 'owner');
      expect(repositories, hasLength(1));
      expect(
        repositories.single,
        isA<GithubRepository>()
            .having((repository) => repository.id, 'id', 123)
            .having((repository) => repository.name, 'name', 'portfolio')
            .having(
              (repository) => repository.htmlUrl,
              'URL',
              'https://github.com/example/portfolio',
            )
            .having((repository) => repository.language, 'language', 'Dart')
            .having((repository) => repository.stargazersCount, 'stars', 4)
            .having((repository) => repository.forksCount, 'forks', 2)
            .having(
              (repository) => repository.updatedAt?.year,
              'updatedAt',
              2026,
            ),
      );
    },
  );

  test('refuse un nom d’utilisateur vide sans envoyer de requête', () async {
    var requestSent = false;
    final client = MockClient((request) async {
      requestSent = true;
      return http.Response('[]', 200);
    });
    addTearDown(client.close);
    final service = GithubService(client: client);

    await expectLater(
      service.getRepositories('  '),
      throwsA(isA<ArgumentError>()),
    );
    expect(requestSent, isFalse);
  });

  test('signale un compte inexistant (404)', () async {
    final client = MockClient(
      (request) async => http.Response('Not Found', 404),
    );
    addTearDown(client.close);
    final service = GithubService(client: client);

    await expectLater(
      service.getRepositories('compte-inexistant'),
      throwsA(isA<GithubUserNotFoundException>()),
    );
  });

  test('signale les autres erreurs HTTP avec leur code', () async {
    final client = MockClient(
      (request) async => http.Response('Service Unavailable', 503),
    );
    addTearDown(client.close);
    final service = GithubService(client: client);

    await expectLater(
      service.getRepositories('exemple'),
      throwsA(
        isA<GithubHttpException>().having(
          (error) => error.statusCode,
          'statusCode',
          503,
        ),
      ),
    );
  });

  test('signale un problème de connexion', () async {
    final client = MockClient((request) async {
      throw http.ClientException('Connexion impossible', request.url);
    });
    addTearDown(client.close);
    final service = GithubService(client: client);

    await expectLater(
      service.getRepositories('exemple'),
      throwsA(isA<GithubNetworkException>()),
    );
  });

  test('retourne une liste vide si GitHub ne renvoie aucun dépôt', () async {
    final client = MockClient((request) async => http.Response('[]', 200));
    addTearDown(client.close);
    final service = GithubService(client: client);

    expect(await service.getRepositories('exemple'), isEmpty);
  });

  test('lit les pages suivantes quand le compte dépasse 100 dépôts', () async {
    final requestedPages = <String>[];
    final client = MockClient((request) async {
      final page = request.url.queryParameters['page']!;
      requestedPages.add(page);

      if (page == '1') {
        final firstPage = List.generate(
          100,
          (index) => GithubRepository(
            id: index,
            name: 'repo-$index',
            htmlUrl: 'https://github.com/exemple/repo-$index',
          ).toJson(),
        );
        return http.Response(jsonEncode(firstPage), 200);
      }

      return http.Response(
        jsonEncode([
          const GithubRepository(
            id: 100,
            name: 'repo-100',
            htmlUrl: 'https://github.com/exemple/repo-100',
          ).toJson(),
        ]),
        200,
      );
    });
    addTearDown(client.close);
    final service = GithubService(client: client);

    final repositories = await service.getRepositories('exemple');

    expect(repositories, hasLength(101));
    expect(requestedPages, ['1', '2']);
  });

  test('détecte la limite de requêtes GitHub (403 / 429)', () async {
    final client = MockClient(
      (request) async => http.Response(
        '{"message": "API rate limit exceeded"}',
        403,
        headers: {'x-ratelimit-remaining': '0'},
      ),
    );
    addTearDown(client.close);
    final service = GithubService(client: client);

    await expectLater(
      service.getRepositories('exemple'),
      throwsA(isA<GithubRateLimitException>()),
    );
  });

  test('signale une réponse JSON illisible', () async {
    final client = MockClient(
      (request) async => http.Response('not-json', 200),
    );
    addTearDown(client.close);
    final service = GithubService(client: client);

    await expectLater(
      service.getRepositories('exemple'),
      throwsA(isA<GithubResponseException>()),
    );
  });
}
