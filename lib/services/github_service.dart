import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/github_repository.dart';

/// Récupère les dépôts publics d'un utilisateur via l'API REST GitHub.
class GithubService {
  GithubService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const int _pageSize = 100;
  static const String _apiVersion = '2022-11-28';

  final http.Client _client;
  final bool _ownsClient;

  /// Retourne tous les dépôts publics possédés par [username].
  ///
  /// Un client peut être injecté pour simuler les réponses lors des tests.
  Future<List<GithubRepository>> getRepositories(String username) async {
    final normalizedUsername = username.trim();
    if (normalizedUsername.isEmpty) {
      throw ArgumentError.value(
        username,
        'username',
        'Le nom est obligatoire.',
      );
    }

    final repositories = <GithubRepository>[];
    var page = 1;

    while (true) {
      final uri = Uri.https(
        'api.github.com',
        '/users/${Uri.encodeComponent(normalizedUsername)}/repos',
        {
          'type': 'owner',
          'sort': 'updated',
          'per_page': '$_pageSize',
          'page': '$page',
        },
      );
      final response = await _get(uri);

      if (response.statusCode == 404) {
        throw GithubUserNotFoundException(normalizedUsername);
      }
      if (_isRateLimited(response)) {
        throw GithubRateLimitException(response.statusCode);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GithubHttpException(response.statusCode);
      }

      final pageRepositories = _parseRepositories(response.body);
      repositories.addAll(pageRepositories);

      if (pageRepositories.length < _pageSize) {
        return repositories;
      }
      page++;
    }
  }

  bool _isRateLimited(http.Response response) {
    if (response.statusCode == 429) return true;
    if (response.statusCode != 403) return false;
    final remaining = response.headers['x-ratelimit-remaining'];
    if (remaining == '0') return true;
    return response.body.toLowerCase().contains('rate limit');
  }

  Future<http.Response> _get(Uri uri) async {
    try {
      return await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': _apiVersion,
              'User-Agent': 'MyPortfolio-StudentApp',
            },
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException catch (error) {
      throw GithubNetworkException('La requête GitHub a expiré.', error);
    } on http.ClientException catch (error) {
      throw GithubNetworkException(
        'Impossible de se connecter à GitHub. Vérifiez votre connexion Internet.',
        error,
      );
    } catch (error) {
      throw GithubNetworkException(
        'Une erreur de connexion à GitHub est survenue.',
        error,
      );
    }
  }

  List<GithubRepository> _parseRepositories(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! List) {
        throw const FormatException('La réponse GitHub n’est pas une liste.');
      }

      return decoded.map((entry) {
        if (entry is! Map) {
          throw const FormatException('Un dépôt reçu est invalide.');
        }
        return GithubRepository.fromJson(Map<String, dynamic>.from(entry));
      }).toList();
    } catch (error) {
      throw GithubResponseException(error);
    }
  }

  /// Ferme le client créé par ce service. Un client injecté reste à son appelant.
  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class GithubServiceException implements Exception {
  const GithubServiceException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message Cause : $cause';
}

class GithubUserNotFoundException extends GithubServiceException {
  const GithubUserNotFoundException(String username)
    : super('Le compte GitHub "$username" est introuvable.');
}

class GithubHttpException extends GithubServiceException {
  const GithubHttpException(this.statusCode, [String? customMessage])
    : super(customMessage ?? 'GitHub a répondu avec le code HTTP $statusCode.');

  final int statusCode;
}

class GithubRateLimitException extends GithubHttpException {
  const GithubRateLimitException(int statusCode)
    : super(
        statusCode,
        'Limite de requêtes GitHub atteinte. Patientez quelques instants puis réessayez.',
      );
}

class GithubNetworkException extends GithubServiceException {
  const GithubNetworkException(super.message, [super.cause]);
}

class GithubResponseException extends GithubServiceException {
  const GithubResponseException(Object cause)
    : super('La réponse de GitHub ne peut pas être lue.', cause);
}
