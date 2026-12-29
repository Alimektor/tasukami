import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings of this application only. Those that are common with `tasu` are
/// in config.toml.
///
/// `sshKey` is a path to a private key for Git. Without it, settings of SSH are
/// used.
typedef Settings = ({ThemeMode themeMode, String? sshKey});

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
  static const _sshKey = 'ssh_key';

  /// Used by `KnownHosts`.
  static const knownHosts = 'known_hosts';

  static Future<SharedPreferencesWithCache> open() =>
      SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: {_themeMode, _sshKey, knownHosts},
        ),
      );

  @override
  Settings build() {
    final preferences = ref.watch(preferencesProvider);
    return (
      themeMode:
          ThemeMode.values.asNameMap()[preferences?.getString(_themeMode)] ??
          ThemeMode.system,
      sshKey: preferences?.getString(_sshKey),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = (themeMode: mode, sshKey: state.sshKey);
    await ref.read(preferencesProvider)?.setString(_themeMode, mode.name);
  }

  /// An empty [path] means that there is no key.
  Future<void> setSshKey(String path) async {
    final key = path.trim();
    state = (themeMode: state.themeMode, sshKey: key.isEmpty ? null : key);
    final preferences = ref.read(preferencesProvider);
    key.isEmpty
        ? await preferences?.remove(_sshKey)
        : await preferences?.setString(_sshKey, key);
  }
}
