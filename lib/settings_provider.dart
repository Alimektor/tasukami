import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings of this application only. Those that are common with `tasu` are
/// in config.toml.
typedef Settings = ({ThemeMode themeMode});

/// Where [Settings] are stored. Without it, for example in tests, they are
/// forgotten when the application is closed.
final preferencesProvider = Provider<SharedPreferencesWithCache?>(
  (ref) => null,
);

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<Settings> {
  static const _themeMode = 'theme_mode';

  static Future<SharedPreferencesWithCache> open() =>
      SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: {_themeMode},
        ),
      );

  @override
  Settings build() {
    final preferences = ref.watch(preferencesProvider);
    return (
      themeMode:
          ThemeMode.values.asNameMap()[preferences?.getString(_themeMode)] ??
          ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = (themeMode: mode);
    await ref.read(preferencesProvider)?.setString(_themeMode, mode.name);
  }
}
