import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/setting.dart';

/// Where values of settings are stored. Without it, for example in tests, they
/// are forgotten when the application is closed.
final preferencesProvider = Provider<SharedPreferencesWithCache?>(
  (ref) => null,
);

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

/// Chosen values of settings.
class Settings {
  final Map<String, String> _values;

  const Settings(this._values);

  T of<T>(Setting<T> setting) {
    final text = _values[setting.key];
    return (text == null ? null : setting.decode(text)) ?? setting.defaultValue;
  }

  bool isChanged<T>(Setting<T> setting) => of(setting) != setting.defaultValue;
}

class SettingsNotifier extends Notifier<Settings> {
  /// Used by `KnownHosts`.
  static const knownHosts = 'known_hosts';

  /// Used by `firstTasksProvider`.
  static const hasExamples = 'has_examples';

  /// Used by `pinsProvider`.
  static const pins = 'pins';

  /// Used by `tagOrderProvider`.
  static const draggedTags = 'dragged_tags';

  /// Used by `chosenPinProvider`.
  static const lastPin = 'last_pin';

  /// Used by `filterProvider`.
  static const lastQuery = 'last_query';

  /// Used by `remindersProvider`.
  static const hasAskedNotifications = 'has_asked_notifications';

  static const _sshKey = 'ssh_key';

  static Future<SharedPreferencesWithCache> open() =>
      SharedPreferencesWithCache.create(
        cacheOptions: SharedPreferencesWithCacheOptions(
          allowList: {
            for (final setting in AppSettings.all) setting.key,
            _sshKey,
            knownHosts,
            hasExamples,
            pins,
            draggedTags,
            lastPin,
            lastQuery,
            hasAskedNotifications,
          },
        ),
      );

  @override
  Settings build() {
    final preferences = ref.watch(preferencesProvider);
    return Settings({
      for (final setting in AppSettings.all)
        setting.key: ?preferences?.getString(setting.key),
    });
  }

  Future<void> set<T>(Setting<T> setting, T value) async {
    final text = setting.encode(value);
    state = Settings({...state._values, setting.key: text});
    await ref.read(preferencesProvider)?.setString(setting.key, text);
  }
}

/// A part of the last filter, which is stored under [key].
///
/// It is always written, so that `AppSettings.rememberFilter` can be turned on
/// at any time, but is read only if the setting is on.
extension type const LastFilterPart(String key) {
  String? restore(Ref ref) {
    final preferences = ref.watch(preferencesProvider);
    // Is needed only at the start: a change of the setting keeps the filter.
    if (ref.read(settingsProvider).of(AppSettings.rememberFilter)) {
      return preferences?.getString(key);
    }
    // Otherwise an old filter could return after the setting is turned on.
    preferences?.remove(key);
    return null;
  }

  void save(Ref ref, String? text) {
    final preferences = ref.read(preferencesProvider);
    text == null || text.isEmpty
        ? preferences?.remove(key)
        : preferences?.setString(key, text);
  }
}

extension SettingRef on WidgetRef {
  /// Returns the value of [setting] and rebuilds the widget when it changes.
  T setting<T>(Setting<T> setting) =>
      watch(settingsProvider.select((settings) => settings.of(setting)));
}

extension SettingProviderRef on Ref {
  T watchSetting<T>(Setting<T> setting) =>
      watch(settingsProvider.select((settings) => settings.of(setting)));
}

/// The path to a private key for Git on a computer. Without it, settings of SSH
/// are used.
final sshKeyPathProvider = NotifierProvider<SshKeyPathNotifier, String?>(
  SshKeyPathNotifier.new,
);

class SshKeyPathNotifier extends Notifier<String?> {
  @override
  String? build() =>
      ref.watch(preferencesProvider)?.getString(SettingsNotifier._sshKey);

  /// An empty [path] means that there is no key.
  Future<void> set(String path) async {
    final key = path.trim();
    state = key.isEmpty ? null : key;
    final preferences = ref.read(preferencesProvider);
    key.isEmpty
        ? await preferences?.remove(SettingsNotifier._sshKey)
        : await preferences?.setString(SettingsNotifier._sshKey, key);
  }
}
