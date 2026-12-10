import '../models/personal_project.dart';
import '../models/profile_entry.dart';
import '../models/student_profile.dart';

/// Données initiales des deux portfolios (tirées de nos CV).
///
/// Elles servent tant que l'étudiant n'a rien modifié : dès qu'il enregistre
/// son profil ou ses projets, ce sont ses données à lui (SharedPreferences)
/// qui sont utilisées.
abstract final class StudentData {
  static const _licence = ProfileEntry(
    title: 'Licence en Informatique, parcours GLSI',
    organization: 'Institut International de Technologie (IIT), Sfax',
    period: '2024 – 2027 (en cours)',
    description: 'Gestion des Logiciels et Systèmes Informatiques.',
  );

  static const _pfeObjective =
      'Recherche un stage de PFE de 4 à 6 mois à partir du 1er février 2027.';

  static final StudentProfile rayhan = StudentProfile(
    studentId: StudentProfile.rayhanId,
    fullName: 'Rayhan Hammi',
    headline:
        'Étudiante en licence Informatique – Développement web et logiciel',
    objective: _pfeObjective,
    biography:
        'Étudiante en 3e année de licence en informatique (GLSI), orientée '
        'développement web full-stack et logiciel. Expérience en ASP.NET Core '
        'MVC, PHP, Java et SQL à travers six projets et un stage d’été, avec '
        'des applications métier intégrant droits d’accès, alertes '
        'automatiques et tableaux de bord.',
    location: 'Sfax, Tunisie',
    linkedinUrl: 'linkedin.com/in/rayhan-hammi',
    institution: 'Institut International de Technologie (IIT), Sfax',
    studyProgram: 'Licence en Informatique — Gestion des Logiciels et Systèmes Informatiques (GLSI)',
    academicYear: '2024–2027',
    skills: [
      'Développement : ASP.NET Core',
      'Développement : React',
      'Développement : PHP',
      'Développement : HTML',
      'Développement : CSS',
      'Développement : JavaScript',
      'Développement : Bootstrap',
      'Développement : Flutter',
      'Langage : C#',
      'Langage : C',
      'Langage : Java',
      'Langage : Python',
      'Langage : Dart',
      'Base de données : SQL Server',
      'Base de données : MySQL',
      'Base de données : Oracle',
      'Technologie : Entity Framework Core',
      'Technologie : ADO.NET',
      'Technologie : ASP.NET Core Identity',
      'Technologie : Git',
      'Outil : Visual Studio',
      'Technologie : Docker',
    ],
    languages: [
      'Arabe – excellent',
      'Français – excellent',
      'Anglais – excellent',
      'Espagnol – notions',
    ],
    certifications: [
      'Certificat de participation – Théâtre, IIT Sfax (avril 2025)',
    ],
    activities: ['Membre du club IEEE – IIT Sfax'],
    softSkills: [
      'Enthousiaste',
      'Optimiste',
      'Sérieuse',
      'Aime le travail en groupe',
    ],
    education: [
      _licence,
      ProfileEntry(
        title: 'Baccalauréat en Sciences expérimentales, mention Bien',
        organization: 'Lycée 15 Novembre 1955, Sfax',
        period: '2024',
      ),
    ],
    experiences: [
      ProfileEntry(
        title: 'Stage d’été en développement web (1 mois et demi)',
        organization: 'IIT, Sfax',
        period: 'Juillet 2026',
        description:
            'Application interne de suivi des partenaires et des conventions '
            '(C#, ASP.NET Core, SQL Server) : deux rôles (administration, '
            'consultation), filtrage par secteur, alertes de renouvellement à '
            '30 jours, archivage, historique et export de rapports.',
      ),
    ],
    interests: [
      'Intelligence artificielle',
      'Cybersécurité des applications web',
      'Informatique appliquée à la médecine',
    ],
    githubUsername: 'hammirayhan-a11y',
    avatarAsset: StudentProfile.rayhanAvatarAsset,
  );

  static final StudentProfile rayen = StudentProfile(
    studentId: StudentProfile.rayenId,
    fullName: 'Rayen Chabbouh',
    headline: 'Étudiant en licence Informatique – Développement web full-stack',
    objective: _pfeObjective,
    biography:
        'Étudiant en 3e année de licence en informatique (GLSI), orienté '
        'développement web full-stack. Expérience en Angular, ASP.NET Core '
        'MVC, PHP et SQL Server à travers six projets et un stage d’été de '
        'trois mois à Sfax. Intérêt marqué pour l’informatique décisionnelle '
        'et la modélisation de bases de données.',
    location: 'Sfax, Tunisie',
    institution: 'Institut International de Technologie (IIT), Sfax',
    studyProgram: 'Licence en Informatique — Gestion des Logiciels et Systèmes Informatiques (GLSI)',
    academicYear: '2024–2027',
    skills: [
      'Développement : Angular',
      'Développement : React',
      'Développement : ASP.NET Core MVC',
      'Développement : PHP',
      'Développement : HTML',
      'Développement : CSS',
      'Développement : JavaScript',
      'Développement : Bootstrap',
      'Développement : Flutter',
      'Langage : C#',
      'Langage : C',
      'Langage : Java',
      'Langage : Python',
      'Langage : Dart',
      'Base de données : SQL Server',
      'Base de données : MySQL',
      'Base de données : Oracle',
      'Technologie : Entity Framework Core',
      'Technologie : ADO.NET',
      'Technologie : PDO',
      'Technologie : ASP.NET Core Identity',
      'Technologie : Git',
      'Outil : Visual Studio',
      'Technologie : Docker',
      'Domaine : Informatique décisionnelle',
      'Domaine : Hadoop',
      'Domaine : Cloud et virtualisation',
    ],
    languages: [
      'Arabe – excellent',
      'Français – excellent',
      'Anglais – excellent',
    ],
    certifications: [
      'Certificat de participation – Théâtre, IIT Sfax (avril 2025)',
    ],
    softSkills: [
      'Sérieux',
      'Leader',
      'Travaille bien sous le stress',
      'Généreux',
    ],
    education: [
      _licence,
      ProfileEntry(
        title: 'Baccalauréat en Économie, option musique',
        organization: 'Lycée secondaire Abou Kacem Echebbi, Sfax',
        period: '2024',
      ),
    ],
    experiences: [
      ProfileEntry(
        title: 'Stage d’été en développement web (3 mois)',
        organization: 'Société de matériel électrique, Sfax',
        period: 'Juin 2026 – Août 2026',
        description:
            'Application de vente de matériel électrique (Angular, PHP, PDO, '
            'SQL Server) : espace client (catalogue, commande avec formulaire '
            'validé) et espace administration (produits, suivi des ventes), '
            'modélisation des produits et des commandes.',
      ),
    ],
    interests: [
      'Informatique décisionnelle (BI)',
      'Modélisation de bases de données',
      'Création de jeux vidéo',
      'Montage vidéo',
    ],
    githubUsername: 'rayenchabbouh16-del',
    avatarAsset: StudentProfile.rayenAvatarAsset,
  );

  static final List<StudentProfile> profiles = [rayhan, rayen];

  static StudentProfile? defaultProfileFor(String studentId) {
    for (final profile in profiles) {
      if (profile.studentId == studentId) {
        return profile;
      }
    }
    return null;
  }

  /// Projets affichés tant que l'étudiant n'a encore rien enregistré.
  static List<PersonalProject> defaultProjectsFor(String studentId) {
    switch (studentId) {
      case StudentProfile.rayhanId:
        return _rayhanProjects;
      case StudentProfile.rayenId:
        return _rayenProjects;
      default:
        return const [];
    }
  }

  static PersonalProject _project({
    required String id,
    required String studentId,
    required String title,
    required String category,
    required String summary,
    required List<String> technologies,
    required String mainLanguage,
    required DateTime start,
    DateTime? end,
    int teamSize = 1,
    String? role,
  }) {
    return PersonalProject(
      id: id,
      studentId: studentId,
      title: title,
      category: category,
      description: summary,
      shortDescription: summary,
      detailedDescription: summary,
      technologies: technologies,
      mainLanguage: mainLanguage,
      isTeamProject: teamSize > 1,
      teamSize: teamSize,
      role: role,
      startDate: start,
      endDate: end,
      status: end == null ? 'En cours' : 'Terminé',
    );
  }

  static PersonalProject _myPortfolio(String studentId) => _project(
    id: '$studentId-myportfolio',
    studentId: studentId,
    title: 'MyPortfolio – Application Flutter',
    category: 'Développement mobile',
    summary:
        'Application mobile qui présente et gère nos deux portfolios : '
        'profils, compétences, projets (ajout, modification, suppression), '
        'données conservées avec SharedPreferences et dépôts GitHub récupérés '
        'par l’API REST.',
    technologies: ['Flutter', 'Dart', 'SharedPreferences', 'API GitHub'],
    mainLanguage: 'Dart',
    start: DateTime(2026, 11, 1),
    teamSize: 2,
    role: 'Développement en binôme',
  );

  static final List<PersonalProject> _rayhanProjects = [
    _myPortfolio(StudentProfile.rayhanId),
    _project(
      id: 'rayhan-efastorder',
      studentId: StudentProfile.rayhanId,
      title: 'EFastOrder – Plateforme de commande pour restaurant',
      category: 'Développement web',
      summary:
          'Menu filtrable, panier en session, facturation automatique, suivi '
          'des commandes et tableau de bord sécurisé des ventes.',
      technologies: [
        'ASP.NET Core MVC',
        'Entity Framework Core',
        'ADO.NET',
        'SQL Server',
      ],
      mainLanguage: 'C#',
      start: DateTime(2026, 5, 1),
      end: DateTime(2026, 5, 31),
    ),
    _project(
      id: 'rayhan-gestion-scolaire',
      studentId: StudentProfile.rayhanId,
      title: 'Application de gestion scolaire',
      category: 'Application desktop',
      summary:
          'Suivi des absences, calcul des moyennes pondérées (30 % DS, 70 % '
          'examen) et édition des bulletins avec rangs et mentions.',
      technologies: ['JavaFX', 'CSS', 'Oracle Database', 'Patron DAO'],
      mainLanguage: 'Java',
      start: DateTime(2026, 5, 1),
      end: DateTime(2026, 5, 31),
      teamSize: 5,
      role: 'Membre de l’équipe de développement',
    ),
    _project(
      id: 'rayhan-clubs',
      studentId: StudentProfile.rayhanId,
      title: 'Plateforme de gestion des clubs universitaires',
      category: 'Développement web',
      summary:
          'Gestion des clubs, membres, adhésions et événements ; système de '
          'points, badges et classement.',
      technologies: ['PHP', 'PDO', 'MySQL', 'Bootstrap'],
      mainLanguage: 'PHP',
      start: DateTime(2026, 4, 1),
      end: DateTime(2026, 4, 30),
    ),
    _project(
      id: 'rayhan-pinceau-magique',
      studentId: StudentProfile.rayhanId,
      title: 'Le Pinceau Magique – Jeu vidéo',
      category: 'Jeu vidéo',
      summary:
          'Jeu où le joueur dessine son parcours ; dessin interactif et '
          'gestion de la caméra.',
      technologies: ['Unity'],
      mainLanguage: 'C#',
      start: DateTime(2026, 4, 1),
      end: DateTime(2026, 4, 30),
    ),
  ];

  static final List<PersonalProject> _rayenProjects = [
    _myPortfolio(StudentProfile.rayenId),
    _project(
      id: 'rayen-efastorder',
      studentId: StudentProfile.rayenId,
      title: 'EFastOrder – Plateforme de commande en ligne',
      category: 'Développement web',
      summary:
          'Recherche multicritère, panier en session, facturation automatique '
          'et tableau de bord des ventes.',
      technologies: [
        'ASP.NET Core MVC',
        'Entity Framework Core',
        'ADO.NET',
        'SQL Server',
      ],
      mainLanguage: 'C#',
      start: DateTime(2026, 5, 1),
      end: DateTime(2026, 5, 31),
    ),
    _project(
      id: 'rayen-gestion-scolaire',
      studentId: StudentProfile.rayenId,
      title: 'Application de gestion scolaire',
      category: 'Application desktop',
      summary:
          'Suivi des absences, calcul des moyennes pondérées, des rangs et des '
          'mentions, génération des bulletins.',
      technologies: ['Java', 'JavaFX', 'CSS', 'Oracle Database', 'Patron DAO'],
      mainLanguage: 'Java',
      start: DateTime(2026, 5, 1),
      end: DateTime(2026, 5, 31),
      teamSize: 5,
      role: 'Membre de l’équipe de développement',
    ),
    _project(
      id: 'rayen-clubs',
      studentId: StudentProfile.rayenId,
      title: 'Plateforme de gestion des clubs universitaires',
      category: 'Développement web',
      summary:
          'Gestion des clubs, membres et événements ; points, badges, '
          'classement et tableau de bord d’activité.',
      technologies: ['PHP', 'PDO', 'MySQL', 'Bootstrap'],
      mainLanguage: 'PHP',
      start: DateTime(2026, 4, 1),
      end: DateTime(2026, 4, 30),
    ),
    _project(
      id: 'rayen-football',
      studentId: StudentProfile.rayenId,
      title: 'Jeu de football',
      category: 'Jeu vidéo',
      summary:
          'Caméra qui suit le ballon, comptage des buts et mise à jour du '
          'score en direct.',
      technologies: ['Unity'],
      mainLanguage: 'C#',
      start: DateTime(2026, 4, 1),
      end: DateTime(2026, 4, 30),
    ),
    _project(
      id: 'rayen-catch-the-stars',
      studentId: StudentProfile.rayenId,
      title: 'Catch the Stars – Jeu web',
      category: 'Jeu vidéo',
      summary:
          'Gestion des collisions, des vies, des niveaux et du score ; mode '
          'accéléré, badges et meilleur score sauvegardé.',
      technologies: ['HTML', 'CSS', 'JavaScript', 'Bootstrap', 'localStorage'],
      mainLanguage: 'JavaScript',
      start: DateTime(2025, 12, 1),
      end: DateTime(2025, 12, 31),
      teamSize: 2,
      role: 'Développement en binôme',
    ),
  ];
}
