import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/data/student_data.dart';
import 'package:my_portfolio/models/profile_entry.dart';
import 'package:my_portfolio/models/student_profile.dart';
import 'package:my_portfolio/services/auth_service.dart';
import 'package:my_portfolio/services/local_storage_service.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  const storage = LocalStorageService();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('affiche les projets des CV tant que rien n’est enregistré', () async {
    final projects = await storage.getProjects('rayhan');
    expect(
      projects.map((p) => p.id),
      StudentData.defaultProjectsFor('rayhan').map((p) => p.id),
    );
    expect(projects.every((p) => p.studentId == 'rayhan'), isTrue);
  });

  test('supprimer tous les projets laisse une liste vide', () async {
    for (final project in await storage.getProjects('rayen')) {
      await storage.deleteProject(project.id, 'rayen');
    }
    expect(await storage.getProjects('rayen'), isEmpty);
  });

  test('réinitialiser remet le profil et les projets de départ', () async {
    final profile = await storage.getProfile('rayhan');
    await storage.saveProfile(profile!.copyWith(fullName: 'Autre nom'));
    await storage.deleteProject('rayhan-efastorder', 'rayhan');
    await storage.saveProfile(
      (await storage.getProfile('rayen'))!.copyWith(fullName: 'Rayen modifié'),
    );

    await storage.resetStudentData('rayhan');

    expect((await storage.getProfile('rayhan'))!.fullName, 'Rayhan Hammi');
    expect(
      (await storage.getProjects('rayhan')).length,
      StudentData.defaultProjectsFor('rayhan').length,
    );
    // L'autre étudiant n'est pas touché.
    expect((await storage.getProfile('rayen'))!.fullName, 'Rayen modifié');
  });

  test('les nouveaux champs du profil passent par toJson / fromJson', () {
    const profile = StudentProfile(
      studentId: 'rayhan',
      headline: 'Développeuse',
      linkedinUrl: 'linkedin.com/in/test',
      languages: ['Français'],
      skillLevels: [SkillLevel(name: 'Flutter', level: 70)],
      experiences: [
        ProfileEntry(title: 'Stage', organization: 'IIT', period: '2026'),
      ],
      certifications: ['Certif'],
      activities: ['Club'],
      softSkills: ['Équipe'],
      interests: ['IA'],
    );
    final copy = StudentProfile.fromJson(profile.toJson());
    expect(copy.headline, 'Développeuse');
    expect(copy.linkedinUrl, 'linkedin.com/in/test');
    expect(copy.languages, ['Français']);
    expect(copy.skillLevels.single.level, 70);
    expect(copy.experiences.single.organization, 'IIT');
    expect(copy.certifications, ['Certif']);
    expect(copy.activities, ['Club']);
    expect(copy.softSkills, ['Équipe']);
    expect(copy.interests, ['IA']);
  });

  test('un ancien profil enregistré reprend les nouveaux champs du CV', () {
    final old = {'studentId': 'rayhan', 'fullName': 'Rayhan Hammi'};
    final profile = StudentProfile.fromJson(old, fallback: StudentData.rayhan);
    expect(profile.headline, StudentData.rayhan.headline);
    expect(profile.experiences, isNotEmpty);
  });

  test('les deux comptes sont créés au premier lancement', () async {
    const auth = AuthService(iterations: 100);
    await auth.ensureDefaultAccounts();
    expect(await auth.isSetupComplete, isTrue);
    expect(
      await auth.loginWithStudent(
        studentId: 'rayen',
        password: AuthService.defaultPasswords['rayen']!,
      ),
      'rayen',
    );
    // Un second appel ne recrée pas les comptes.
    await auth.ensureDefaultAccounts();
    expect(await auth.configuredStudentIds(), ['rayhan', 'rayen']);
  });
}
