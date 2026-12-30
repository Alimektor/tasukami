import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  late SharedPreferencesWithCache preferences;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = await SettingsNotifier.open();
  });

  /// Starts the application again with the same preferences.
  ProviderContainer start() {
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        configStoreProvider.overrideWith((ref) => MemoryTaskStore()),
        sharedStoreProvider.overrideWith((ref) => null),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  void use(ProviderContainer container, Pin? pin, String query) {
    container.read(chosenPinProvider.notifier).choose(pin);
    container.read(filterProvider.notifier).setQuery(query);
  }

  void expectFilter(ProviderContainer container, Pin? pin, String query) {
    expect(container.read(chosenPinProvider), pin);
    expect(container.read(filterProvider).query, query);
  }

  Future<void> remember(ProviderContainer container, bool value) => container
      .read(settingsProvider.notifier)
      .set(AppSettings.rememberFilter, value);

  test('remembers the chosen filter and the typed text', () {
    use(start(), const Pin('@home'), 'today');
    final container = start();
    expectFilter(container, const Pin('@home'), 'today');
    expect(container.read(currentFilterProvider)!.query, '@home & today');

    use(container, null, '');
    expectFilter(start(), null, '');
  });

  test('remembers a renamed filter', () {
    final container = start();
    use(container, Pin.filter('Work'), '');
    container
        .read(chosenPinProvider.notifier)
        .rename(Pin.filter('Work'), Pin.filter('Office'));
    expectFilter(start(), Pin.filter('Office'), '');
  });

  test('remembers the last valid text', () {
    final container = start();
    use(container, null, 'today');
    container.read(filterProvider.notifier).setQuery('(today');
    expectFilter(start(), null, 'today');
  });

  test('does not restore the filter if the setting is off', () async {
    final container = start();
    use(container, const Pin('+cat'), 'today');
    await remember(container, false);
    expectFilter(container, const Pin('+cat'), 'today');

    // The old filter does not return when the setting is turned on again.
    final next = start();
    expectFilter(next, null, '');
    await remember(next, true);
    expectFilter(start(), null, '');
  });

  test('remembers the current filter when the setting is turned on', () async {
    await remember(start(), false);
    final container = start();
    use(container, const Pin('+cat'), 'today');
    await remember(container, true);
    expectFilter(start(), const Pin('+cat'), 'today');
  });
}
