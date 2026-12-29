import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/reminders/reminder.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Tasks that the user has put off. Notifications change them in another
/// isolate, so they are always read from the storage.
class SnoozeStore {
  static const _key = 'snoozed';
  static const duration = Duration(hours: 1);

  const SnoozeStore();

  SharedPreferencesAsync get _preferences => SharedPreferencesAsync();

  Future<Snoozed> read() async {
    final lines = await _preferences.getStringList(_key) ?? const [];
    final snoozed = <String, DateTime>{};
    for (final line in lines) {
      if (line.split('\n') case [final time, final task]) {
        final at = DateTime.tryParse(time);
        if (at != null) snoozed[task] = at;
      }
    }
    return snoozed;
  }

  Future<void> add(String line, {DateTime? now}) async {
    final moment = now ?? DateTime.now();
    final snoozed = {...await read(), line: moment.add(duration)}
      ..removeWhere((_, at) => !at.isAfter(moment));
    await _preferences.setStringList(_key, [
      for (final MapEntry(key: task, value: at) in snoozed.entries)
        '${at.toIso8601String()}\n$task',
    ]);
  }
}

final snoozeStoreProvider = Provider<SnoozeStore>((ref) => const SnoozeStore());

/// Plans notifications for [entries] as [settings] say.
Future<List<Reminder>> remindersFor(
  Iterable<TaskEntry> entries,
  Settings settings,
  SnoozeStore store,
) async => planReminders(
  entries,
  now: DateTime.now(),
  hasTasks: settings.of(AppSettings.tasksWithTime),
  summaryTime: settings.of(AppSettings.morningSummary)
      ? settings.of(AppSettings.summaryTime)
      : null,
  snoozed: await store.read(),
);

/// What the system lets the application do.
typedef ReminderAccess = ({bool isAllowed, bool isExact});

/// Is `null` until it is known, or if there are no notifications.
final remindersProvider = NotifierProvider<RemindersNotifier, ReminderAccess?>(
  RemindersNotifier.new,
);

/// Updates notifications after every change of tasks and settings.
class RemindersNotifier extends Notifier<ReminderAccess?> {
  static const delay = Duration(milliseconds: 500);

  Timer? _timer;
  Future<void> _previous = Future.value();
  List<Reminder>? _planned;

  Notifications? get _notifications => ref.read(notificationsProvider);

  @override
  ReminderAccess? build() {
    if (ref.watch(notificationsProvider) == null) return null;
    ref.onDispose(() => _timer?.cancel());
    ref.listen(taskListProvider, (_, _) => _plan(), fireImmediately: true);
    ref.listen(settingsProvider, (previous, settings) {
      final hasSummary = settings.of(AppSettings.morningSummary);
      if (hasSummary && !(previous?.of(AppSettings.morningSummary) ?? true)) {
        ask();
      }
      _plan();
    });
    unawaited(checkAccess());
    return null;
  }

  /// Several changes in a row are planned together.
  void _plan() {
    _timer?.cancel();
    _timer = Timer(delay, () => _previous = _previous.then((_) => _update()));
  }

  Future<void> _update() async {
    final entries = ref.mounted ? ref.read(taskListProvider).value : null;
    if (entries == null) return;
    try {
      final reminders = await remindersFor(
        entries,
        ref.read(settingsProvider),
        ref.read(snoozeStoreProvider),
      );
      if (!ref.mounted || listEquals(reminders, _planned)) return;
      await _notifications?.schedule(reminders);
      _planned = reminders;
    } catch (error, stack) {
      // Tasks are more important, so there is no message for the user.
      _planned = null;
      debugPrint('Reminders are not planned: $error\n$stack');
    }
  }

  /// Is also called when the application is opened again: the user could change
  /// the permission, and notifications could be used in the meantime.
  Future<void> checkAccess() async {
    final notifications = _notifications;
    if (notifications == null) return;
    try {
      final access = (
        isAllowed: await notifications.isAllowed(),
        isExact: await notifications.isExact(),
      );
      if (!ref.mounted) return;
      if (access != state) _planned = null;
      state = access;
      _plan();
    } catch (error) {
      debugPrint('Notifications do not work: $error');
    }
  }

  /// Asks for the permission, but only once.
  Future<void> ask() async {
    final preferences = ref.read(preferencesProvider);
    if (_notifications == null ||
        (state?.isAllowed ?? false) ||
        (preferences?.getBool(SettingsNotifier.hasAskedNotifications) ??
            false)) {
      return;
    }
    await preferences?.setBool(SettingsNotifier.hasAskedNotifications, true);
    await _request((notifications) => notifications.request());
  }

  /// Opens settings of the system.
  Future<void> openSettings() =>
      _request((notifications) => notifications.openSettings());

  Future<void> allowExact() =>
      _request((notifications) => notifications.requestExact());

  Future<void> _request(
    Future<void> Function(Notifications notifications) action,
  ) async {
    try {
      await action(_notifications!);
    } catch (error) {
      debugPrint('Notifications do not work: $error');
    }
    if (ref.mounted) await checkAccess();
  }

  /// Reminds about the task again later.
  Future<void> snooze(String line) async {
    await ref.read(snoozeStoreProvider).add(line);
    if (ref.mounted) _plan();
  }
}
