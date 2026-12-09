import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:my_portfolio/services/settings_service.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('le thème clair est le défaut et le mode choisi est restauré', () async {
    const settings = SettingsService();
    expect(await settings.loadDarkMode(), isFalse);

    await settings.saveDarkMode(true);
    expect(await const SettingsService().loadDarkMode(), isTrue);

    await settings.saveDarkMode(false);
    expect(await const SettingsService().loadDarkMode(), isFalse);
  });

  test('changer le thème ne supprime pas la session locale', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'local_auth_session': 'rayhan',
        });
    await const SettingsService().saveDarkMode(true);
    final preferences = SharedPreferencesAsync();
    expect(await preferences.getString('local_auth_session'), 'rayhan');
  });
}
