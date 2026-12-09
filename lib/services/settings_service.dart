import 'package:shared_preferences/shared_preferences.dart';

/// Préférences de l'application (Atelier 9) : uniquement le thème clair/sombre.
///
/// Les valeurs sont stockées avec [SharedPreferencesAsync] et ne touchent
/// jamais aux comptes ni aux projets des étudiants.
class SettingsService {
  const SettingsService({SharedPreferencesAsync? preferences})
    : _providedPreferences = preferences;

  static const String _darkModeKey = 'app_theme_mode';

  final SharedPreferencesAsync? _providedPreferences;

  SharedPreferencesAsync get _preferences =>
      _providedPreferences ?? SharedPreferencesAsync();

  /// Retourne `true` si l'utilisateur a choisi le thème sombre.
  Future<bool> loadDarkMode() async {
    final value = await _preferences.getString(_darkModeKey);
    return value == 'dark';
  }

  Future<void> saveDarkMode(bool darkMode) async {
    await _preferences.setString(_darkModeKey, darkMode ? 'dark' : 'light');
  }
}
