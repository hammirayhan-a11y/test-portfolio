# MyPortfolio — Mon portfolio étudiant

Projet DS de Développement mobile (Flutter), réalisé en binôme par
**Rayhan Hammi** et **Rayen Chabbouh** (Licence GLSI, IIT Sfax).

L'application présente et gère les portfolios des deux étudiants : chacun a son
propre espace (profil, compétences, projets), ses données restent séparées et
sont conservées sur l'appareil. Les dépôts publics de chaque étudiant sont
récupérés depuis l'API REST GitHub.

## Lancer l'application

```powershell
flutter pub get
flutter run -d chrome --web-port=8080
```

Dans Chrome, gardez toujours le même port (8080) : le navigateur range les
données par adresse, et un autre port donnerait un stockage vide. Dans VS Code,
la configuration « MyPortfolio (Chrome, port fixe 8080) » de
`.vscode/launch.json` le fait automatiquement. Sur émulateur ou téléphone,
`flutter run` suffit.

L'application s'ouvre directement sur la connexion : les comptes `rayhan` et
`rayen` sont créés automatiquement au premier lancement, avec les mots de passe
de départ définis dans `AuthService.defaultPasswords`. Chacun peut ensuite
changer le sien (bouton « Mot de passe »). Tout reste en local : il n'y a pas
de serveur.

## Fonctionnalités et barème

| Critère | Où le trouver |
| --- | --- |
| Interface, deux portfolios | `HomePage` (page Binôme) : cartes des deux étudiants ; un tap ouvre le portfolio en lecture seule |
| Navigation | `Navigator.push` / `pop` + `MaterialPageRoute`, `Drawer` (`AppDrawer`), retour de l'AppBar |
| Informations du portfolio | `PortfolioPage` : identité, titre et objectif, parcours académique, compétences groupées et compétences phares (barres de niveau), expériences et formation (frise), langues, certifications, activités, qualités, centres d'intérêt, coordonnées et LinkedIn |
| Ajout / modification / suppression | Projets : `ProjectsPage` (recherche, filtre par statut, tri) + `ProjectFormPage` ; profil, compétences, expériences et formation (`showModalBottomSheet`) : `ProfileEditPage` |
| Persistance | `LocalStorageService` et `SettingsService` : `SharedPreferencesAsync` + `jsonEncode` / `toJson` / `fromJson` ; profil et projets de départ tirés des CV (`StudentData`) ; « Réinitialiser mes données » dans les Paramètres |
| API REST | `GithubService` (package `http`) + `FutureBuilder` dans `GithubRepositoriesPage` : chargement, erreur, réessayer ; résumé GitHub (dépôts, étoiles, langage principal) sur le portfolio |
| Paramètres | `SettingsPage` : thème clair/sombre conservé par `MyApp` (callbacks, comme l'Atelier 9) |

## Structure du code

```
lib/
  main.dart, app.dart        point d'entrée, MyApp (thème global)
  data/                      données initiales des deux étudiants
  models/                    StudentProfile, PersonalProject, GithubRepository, AuthAccount
  services/                  AuthService, LocalStorageService, SettingsService, GithubService
  pages/                     une page par écran (connexion, portfolio, projets, GitHub, paramètres…)
  widgets/                   widgets réutilisables (AppDrawer, StudentAvatar, marque…)
  theme/                     couleurs et thèmes clair/sombre
  utils/                     validation des formulaires
test/                        tests unitaires et tests de widgets (`flutter test`)
```

## Éléments qui vont au-delà des ateliers

Ces éléments ne sont pas vus dans les ateliers 1 à 9 ; il faut savoir les
expliquer à l'oral :

- `cryptography` : les mots de passe ne sont jamais stockés en clair, seulement
  une empreinte PBKDF2 avec un sel aléatoire.
- `url_launcher` : ouvre les liens GitHub et les liens des projets dans le
  navigateur.
- Animations d'entrée (`AnimationController`, `FadeTransition`) et palette
  personnalisée (`ThemeExtension`).
