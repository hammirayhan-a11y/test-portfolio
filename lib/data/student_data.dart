import '../models/student_profile.dart';

/// Données initiales connues pour les deux portfolios.
abstract final class StudentData {
  static final StudentProfile rayhan = StudentProfile(
    studentId: StudentProfile.rayhanId,
    fullName: 'Rayhan Hammi',
    location: 'Sfax',
    institution: 'Institut International de Technologie (IIT), Sfax',
    studyProgram: 'Licence en Informatique — Génie Logiciel et Systèmes d’Information (GLSI)',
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
      'Langue : arabe',
      'Langue : français',
      'Langue : anglais',
      'Langue : espagnol (notions)',
    ],
    githubUsername: 'hammirayhan-a11y',
    avatarAsset: StudentProfile.rayhanAvatarAsset,
  );

  static final StudentProfile rayen = StudentProfile(
    studentId: StudentProfile.rayenId,
    fullName: 'Rayen Chabbouh',
    location: 'Sfax',
    institution: 'Institut International de Technologie (IIT), Sfax',
    studyProgram: 'Licence en Informatique — Génie Logiciel et Systèmes d’Information (GLSI)',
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
      'Domaine : Business Intelligence',
      'Domaine : Hadoop',
      'Domaine : Cloud et virtualisation',
      'Langue : arabe',
      'Langue : français',
      'Langue : anglais',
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
}
