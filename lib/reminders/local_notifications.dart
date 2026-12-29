import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/reminders/reminder.dart';
import 'package:tasukami/reminders/reminder_title.dart';
import 'package:timezone/timezone.dart' as tz;

typedef ReminderCallback = void Function(ReminderAction action, String line);

/// [Notifications] on all systems that the application supports.
class LocalNotifications implements Notifications {
  static const _category = 'task';

  final FlutterLocalNotificationsPlugin _plugin;
  final Texts _texts;

  /// Linux and Windows show notifications, but do not plan them here.
  final List<Timer> _timers = [];

  LocalNotifications._(this._plugin, this._texts);

  /// Opens notifications. If the application is not in front, [onBackground] is
  /// called in another isolate, so it must be a top-level function.
  static Future<LocalNotifications> open(
    Texts texts, {
    ReminderCallback? onAction,
    required DidReceiveBackgroundNotificationResponseCallback onBackground,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();
    final darwin = DarwinInitializationSettings(
      // The user is asked later.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          _category,
          actions: [
            DarwinNotificationAction.plain(
              ReminderAction.done.name,
              texts.reminderDone,
            ),
            DarwinNotificationAction.plain(
              ReminderAction.snooze.name,
              texts.reminderSnooze,
            ),
          ],
        ),
      ],
    );
    await plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_notification'),
        iOS: darwin,
        macOS: darwin,
        linux: LinuxInitializationSettings(
          defaultActionName: texts.reminderOpen,
        ),
        windows: const WindowsInitializationSettings(
          appName: 'Tasukami',
          appUserModelId: 'io.github.alimektor.tasukami',
          guid: 'b0f0a3a6-5d0c-4c52-9a55-6f3c1f0f8a11',
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (parseResponse(response) case (final action, final line)?) {
          onAction?.call(action, line);
        }
      },
      onDidReceiveBackgroundNotificationResponse: onBackground,
    );
    return LocalNotifications._(plugin, texts);
  }

  /// Returns `null` if [response] is not about a task.
  static (ReminderAction, String)? parseResponse(
    NotificationResponse response,
  ) {
    // Windows returns only one text for a button.
    final action = ReminderAction.values.asNameMap()[response.actionId];
    final line = response.payload;
    if (line == null || line.isEmpty) return null;
    return (action ?? ReminderAction.open, line);
  }

  /// The task whose notification has started the application, or `null`.
  Future<String?> launchLine() async {
    if (needsOpenApp) return null;
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final response = details.notificationResponse;
    return response == null ? null : parseResponse(response)?.$2;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  IOSFlutterLocalNotificationsPlugin? get _iOS =>
      _plugin.resolvePlatformSpecificImplementation();

  MacOSFlutterLocalNotificationsPlugin? get _macOS =>
      _plugin.resolvePlatformSpecificImplementation();

  @override
  bool get needsOpenApp => Platform.isLinux || Platform.isWindows;

  @override
  Future<bool> isAllowed() async {
    if (needsOpenApp) return true;
    if (Platform.isAndroid) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    final options = await (Platform.isIOS
        ? _iOS?.checkPermissions()
        : _macOS?.checkPermissions());
    return options?.isEnabled ?? false;
  }

  @override
  Future<bool> isExact() async =>
      !Platform.isAndroid ||
      (await _android?.canScheduleExactNotifications() ?? false);

  @override
  Future<void> request() async {
    await _android?.requestNotificationsPermission();
    await _iOS?.requestPermissions(alert: true, sound: true);
    await _macOS?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<void> requestExact() async =>
      await _android?.requestExactAlarmsPermission();

  @override
  Future<void> openSettings() async =>
      await _plugin.openAppNotificationSettings();

  @override
  Future<void> schedule(List<Reminder> reminders) async {
    if (needsOpenApp) {
      for (final timer in _timers) {
        timer.cancel();
      }
      _timers
        ..clear()
        ..addAll([
          for (final reminder in reminders)
            Timer(
              reminder.at.difference(DateTime.now()),
              () => unawaited(_show(reminder)),
            ),
        ]);
      return;
    }
    await _plugin.cancelAllPendingNotifications();
    final mode = await isExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final reminder in reminders) {
      final (:id, :title, :body, :details) = _contentOf(reminder);
      // It could take some time to plan the previous ones.
      if (!reminder.at.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        payload: reminder.line,
        // It is the same moment in any time zone.
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: details,
        androidScheduleMode: mode,
      );
    }
  }

  Future<void> _show(Reminder reminder) async {
    final (:id, :title, :body, :details) = _contentOf(reminder);
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: reminder.line,
        notificationDetails: details,
      );
    } catch (_) {
      // For example, there is no notification server on Linux.
    }
  }

  ({int id, String title, String? body, NotificationDetails details})
  _contentOf(Reminder reminder) {
    // The number is the same after a restart, unlike hashCode.
    final key = '${reminder.line}${reminder.at.toIso8601String()}';
    final id = key.codeUnits.fold(
      0,
      (hash, unit) => (hash * 31 + unit) & 0x7fffffff,
    );
    if (reminder.summary case final summary?) {
      return (
        id: id,
        title: _texts.summary(summary.today, summary.overdue),
        body: null,
        details: NotificationDetails(
          android: AndroidNotificationDetails('summary', _texts.morningSummary),
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
          linux: const LinuxNotificationDetails(),
          windows: const WindowsNotificationDetails(),
        ),
      );
    }
    final buttons = {
      ReminderAction.done: _texts.reminderDone,
      ReminderAction.snooze: _texts.reminderSnooze,
    };
    const darwin = DarwinNotificationDetails(categoryIdentifier: _category);
    return (
      id: id,
      title: reminderTitle(reminder.line!),
      body: null,
      details: NotificationDetails(
        android: AndroidNotificationDetails(
          'tasks',
          _texts.tasksWithTime,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            for (final MapEntry(key: action, value: title) in buttons.entries)
              AndroidNotificationAction(action.name, title),
          ],
        ),
        iOS: darwin,
        macOS: darwin,
        linux: LinuxNotificationDetails(
          actions: [
            for (final MapEntry(key: action, value: title) in buttons.entries)
              LinuxNotificationAction(key: action.name, label: title),
          ],
        ),
        windows: const WindowsNotificationDetails(),
      ),
    );
  }
}
