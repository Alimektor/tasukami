import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Settings of stats for all devices. They are empty if nothing is shared.
final _sharedStatsProvider = FutureProvider<StatsSettings>((ref) async {
  // Shared filters are in the same file, which is read again after changes and
  // synchronization.
  ref.watch(savedFiltersProvider);
  final store = await ref.watch(sharedStoreProvider.future);
  return StatsSettings.parse(await store?.read() ?? '');
}, retry: neverRetry);

/// The value of `AppSettings.taskRate` or `AppSettings.defaultEstimate`: the
/// shared one, or the one of this device.
final statsTimeProvider = Provider.family<Duration, DurationSetting>((
  ref,
  setting,
) {
  final shared = ref.watch(_sharedStatsProvider).value;
  return (setting == AppSettings.taskRate ? shared?.rate : shared?.estimate) ??
      ref.watchSetting(setting);
});

/// Changes [setting] on this device, and for all devices if settings are
/// shared.
///
/// Returns a message for the user if it failed, or `null` otherwise.
Future<String?> setStatsTime(
  WidgetRef ref,
  DurationSetting setting,
  Duration value,
) async {
  final settings = ref.read(settingsProvider.notifier);
  final error = await ref
      .read(savedFiltersProvider.notifier)
      .changeShared(
        (store) => setting == AppSettings.taskRate
            ? StatsSettings.save(store, rate: value)
            : StatsSettings.save(store, estimate: value),
      );
  if (error == null) await settings.set(setting, value);
  return error;
}
