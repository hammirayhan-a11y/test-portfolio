import 'package:flutter_test/flutter_test.dart';

import 'package:my_portfolio/models/personal_project.dart';
import 'package:my_portfolio/utils/project_validation.dart';

void main() {
  test('lit un ancien projet sans les champs ajoutés', () {
    final project = PersonalProject.fromJson({
      'id': 'old-1',
      'studentId': 'rayhan',
      'title': 'Ancien portfolio',
      'description': 'Description conservée depuis le format précédent.',
      'technologies': ['Flutter'],
      'projectUrl': 'https://example.com',
    });

    expect(project.id, 'old-1');
    expect(project.studentId, 'rayhan');
    expect(project.description, contains('conservée'));
    expect(project.shortDescription, project.description);
    expect(project.detailedDescription, project.description);
    expect(project.category, 'Autre');
    expect(project.status, 'En cours');
    expect(project.startDate, isNull);
    expect(project.toJson()['projectUrl'], 'https://example.com');
  });

  test('sérialise les nouveaux champs sans perdre les anciens', () {
    final project = PersonalProject(
      id: 'new-1',
      studentId: 'rayen',
      title: 'Application mobile',
      description: 'Une description courte conservée.',
      technologies: const ['Flutter', 'Dart'],
      projectUrl: 'https://demo.example',
      subtitle: 'Une application de démonstration',
      category: 'Développement mobile',
      shortDescription: 'Une application mobile pour montrer mon travail.',
      detailedDescription: 'Le projet décrit les besoins, les choix techniques et le résultat obtenu.',
      mainLanguage: 'Dart',
      isTeamProject: true,
      role: 'Développeur mobile',
      teamSize: 3,
      startDate: DateTime(2025, 2, 1),
      endDate: DateTime(2025, 3, 1),
      status: 'Terminé',
      githubUrl: 'https://github.com/example/repo',
      demoUrl: 'https://demo.example/app',
      documentationUrl: 'https://docs.example/project',
    );
    final restored = PersonalProject.fromJson(project.toJson());

    expect(restored.id, project.id);
    expect(restored.studentId, 'rayen');
    expect(restored.description, project.description);
    expect(restored.projectUrl, project.projectUrl);
    expect(restored.subtitle, project.subtitle);
    expect(restored.category, project.category);
    expect(restored.shortDescription, project.shortDescription);
    expect(restored.detailedDescription, project.detailedDescription);
    expect(restored.mainLanguage, 'Dart');
    expect(restored.isTeamProject, isTrue);
    expect(restored.teamSize, 3);
    expect(restored.startDate, DateTime(2025, 2, 1));
    expect(restored.endDate, DateTime(2025, 3, 1));
    expect(restored.status, 'Terminé');
    expect(restored.githubUrl, project.githubUrl);
    expect(restored.demoUrl, project.demoUrl);
    expect(restored.documentationUrl, project.documentationUrl);
  });

  test('valide les titres, noms, accents français et rejette les chiffres initiaux', () {
    expect(ProjectValidation.title('   '), isNotNull);
    expect(ProjectValidation.title('ab'), isNotNull);
    expect(ProjectValidation.title('123 Projet'), isNotNull);
    expect(ProjectValidation.title('---'), isNotNull);
    expect(ProjectValidation.title('Évaluation académique'), isNull);
    expect(ProjectValidation.title('Portfolio'), isNull);

    expect(ProjectValidation.personName('1Rayhan'), isNotNull);
    expect(ProjectValidation.personName('Rayhan Hammi'), isNull);
    expect(ProjectValidation.personName('Élodie Chabbouh'), isNull);
  });

  test('valide descriptions, email, téléphone et années académiques', () {
    expect(ProjectValidation.shortDescription('trop court'), isNotNull);
    expect(
      ProjectValidation.shortDescription(
        'Une description suffisamment longue.',
      ),
      isNull,
    );
    expect(ProjectValidation.detailedDescription('trop court'), isNotNull);
    expect(
      ProjectValidation.detailedDescription(
        'Une description détaillée qui dépasse largement quarante caractères.',
      ),
      isNull,
    );

    expect(ProjectValidation.email('invalide@'), isNotNull);
    expect(ProjectValidation.email('rayhan@iit.tn'), isNull);

    expect(ProjectValidation.phone('12'), isNotNull);
    expect(ProjectValidation.phone('+216 22 333 444'), isNull);

    expect(ProjectValidation.academicYear('2027-2024'), isNotNull);
    expect(ProjectValidation.academicYear('2024–2027'), isNull);
  });

  test('valide les liens HTTP et HTTPS facultatifs', () {
    expect(ProjectValidation.url(null), isNull);
    expect(ProjectValidation.url(''), isNull);
    expect(ProjectValidation.url('https://github.com/example/project'), isNull);
    expect(ProjectValidation.url('http://example.com'), isNull);
    expect(ProjectValidation.url('javascript:alert(1)'), isNotNull);
    expect(ProjectValidation.url('example.com'), isNotNull);
    expect(ProjectValidation.url('https://'), isNotNull);
    expect(ProjectValidation.url('https://mon site.com'), isNotNull);
  });

  test('valide dates de début, fin et statut', () {
    final today = DateTime(2026, 12, 7);
    expect(
      ProjectValidation.dates(
        start: null,
        end: null,
        status: 'En cours',
        today: today,
      ),
      isNotNull,
    );
    expect(
      ProjectValidation.dates(
        start: DateTime(2026, 3, 1),
        end: DateTime(2026, 2, 1),
        status: 'Terminé',
        today: today,
      ),
      contains('précéder'),
    );
    expect(
      ProjectValidation.dates(
        start: DateTime(2026, 3, 1),
        end: null,
        status: 'Terminé',
        today: today,
      ),
      contains('date de fin'),
    );
    expect(
      ProjectValidation.dates(
        start: DateTime(2026, 3, 1),
        end: DateTime(2026, 12, 8),
        status: 'En cours',
        today: today,
      ),
      contains('future'),
    );
    expect(
      ProjectValidation.dates(
        start: DateTime(2026, 3, 1),
        end: DateTime(2026, 3, 4),
        status: 'Terminé',
        today: today,
      ),
      isNull,
    );
    expect(
      ProjectValidation.dates(
        start: DateTime(2027, 1, 1),
        end: null,
        status: 'En cours',
        today: today,
      ),
      contains('futur'),
    );
  });

  test('rejette une taille incohérente et les technologies en double', () {
    expect(ProjectValidation.teamSize(isTeam: false, value: '1'), isNull);
    expect(ProjectValidation.teamSize(isTeam: false, value: '2'), isNotNull);
    expect(ProjectValidation.teamSize(isTeam: true, value: '1'), isNotNull);
    expect(ProjectValidation.teamSize(isTeam: true, value: '5'), isNull);
    expect(ProjectValidation.teamSize(isTeam: true, value: '21'), isNotNull);
    expect(
      ProjectValidation.containsTechnology(['Flutter'], ' flutter '),
      isTrue,
    );
  });
}
