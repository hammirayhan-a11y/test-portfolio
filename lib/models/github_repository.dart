class GithubRepository {
  const GithubRepository({
    required this.id,
    required this.name,
    required this.htmlUrl,
    this.description,
    this.language,
    this.stargazersCount = 0,
    this.forksCount,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String htmlUrl;
  final String? description;
  final String? language;
  final int stargazersCount;
  final int? forksCount;
  final DateTime? updatedAt;

  factory GithubRepository.fromJson(Map<String, dynamic> json) {
    return GithubRepository(
      id: json['id'] as int,
      name: json['name'] as String,
      htmlUrl: json['html_url'] as String,
      description: json['description'] as String?,
      language: json['language'] as String?,
      stargazersCount: json['stargazers_count'] as int? ?? 0,
      forksCount: json['forks_count'] as int?,
      updatedAt: DateTime.tryParse(
        (json['updated_at'] as String?) ?? (json['pushed_at'] as String?) ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'html_url': htmlUrl,
      'description': description,
      'language': language,
      'stargazers_count': stargazersCount,
      if (forksCount != null) 'forks_count': forksCount,
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}
