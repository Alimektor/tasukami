import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show NotificationResponse;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/reminders/local_notifications.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/reminders/reminders_provider.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// The name of the port that tells the open application about changes.
const _portName = 'tasukami.reminders';

/// Handles a button of a notification without opening the application.
@pragma('vm:entry-point')
Future<void> onBackgroundNotification(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final parsed = LocalNotifications.parseResponse(response);
  if (parsed == null) return;
  final (action, line) = parsed;
  final container = ProviderContainer(
    overrides: [
      preferencesProvider.overrideWithValue(await SettingsNotifier.open()),
    ],
  );
  try {
    final service = await TaskService.open(
      await container.read(taskStoreProvider.future),
    );
    await performReminderAction(
      action,
      line,
      service,
      container.read(snoozeStoreProvider),
    );
    final notifications = await LocalNotifications.open(
      lookupTexts(const Locale('en')),
      onBackground: onBackgroundNotification,
    );
    await notifications.schedule(
      await remindersFor(
        service.entries,
        container.read(settingsProvider),
        container.read(snoozeStoreProvider),
      ),
    );
  } finally {
    container.dispose();
    IsolateNameServer.lookupPortByName(_portName)?.send(null);
  }
}

/// Changes the task with [line]. Does nothing if there is no such task now.
Future<void> performReminderAction(
  ReminderAction action,
  String line,
  TaskService service,
  SnoozeStore snoozed,
) async {
  switch (action) {
    case ReminderAction.done:
      final entries = service.entries.pending.where(
        (entry) => entry.line == line,
      );
      if (entries.isNotEmpty) await service.complete(entries.first);
    case ReminderAction.snooze:
      await snoozed.add(line);
    case ReminderAction.open:
  }
}

final reminderActionsProvider = Provider<ReminderActions>(ReminderActions.new);

/// Handles notifications while the application is open.
class ReminderActions {
  final Ref _ref;

  ReminderActions(this._ref);

  /// Tasks could be changed by [onBackgroundNotification].
  void listenToBackground() {
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(_portName);
    IsolateNameServer.registerPortWithName(port.sendPort, _portName);
    port.listen((_) => _ref.read(taskListProvider.notifier).refresh());
    _ref.onDispose(port.close);
  }

  Future<void> perform(ReminderAction action, String line) async {
    if (action == ReminderAction.snooze) {
      return _ref.read(remindersProvider.notifier).snooze(line);
    }
    final entries = await _ref.read(taskListProvider.future);
    final entry = entries.where((entry) => entry.line == line).firstOrNull;
    final actions = _ref.read(taskActionsProvider);
    if (entry == null) {
      _ref.read(homeTabProvider.notifier).open(HomeTab.tasks);
    } else if (action == ReminderAction.done) {
      if (entry.task.completion != Completion.completed) actions.toggle(entry);
    } else {
      _ref.read(homeTabProvider.notifier).open(HomeTab.tasks);
      actions.openForm(entry);
    }
  }
}
