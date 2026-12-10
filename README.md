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

Au premier lancement, chaque étudiant crée son identifiant et un mot de passe
personnel (8 caractères minimum, différent de celui du binôme). Tout reste en
local : il n'y a pas de serveur.

## Fonctionnalités et barème

| Critère | Où le trouver |
| --- | --- |
| Interface, deux portfolios | `HomePage` (page Binôme) : cartes des deux étudiants ; un tap ouvre le portfolio en lecture seule |
| Navigation | `Navigator.push` / `pop` + `MaterialPageRoute`, `Drawer` (`AppDrawer`), retour de l'AppBar |
| Informations du portfolio | `PortfolioPage` : identité, parcours académique, compétences groupées par catégorie, coordonnées |
| Ajout / modification / suppression | Projets : `ProjectsPage` + `ProjectFormPage` ; profil et compétences : `ProfileEditPage` |
| Persistance | `LocalStorageService` et `SettingsService` : `SharedPreferencesAsync` + `jsonEncode` / `toJson` / `fromJson` |
| API REST | `GithubService` (package `http`) + `FutureBuilder` dans `GithubRepositoriesPage` : chargement, erreur, réessayer |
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
