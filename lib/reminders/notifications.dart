import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/reminders/reminder.dart';

/// What the user did with a notification about a task.
enum ReminderAction { open, done, snooze }

/// Notifications of the system.
abstract interface class Notifications {
  /// Whether they work only while the application is open.
  bool get needsOpenApp;

  Future<bool> isAllowed();

  /// Whether they can be shown exactly at the chosen time.
  Future<bool> isExact();

  /// Asks the user for the permission. The system can refuse to ask twice.
  Future<void> request();

  Future<void> requestExact();

  Future<void> openSettings();

  /// Replaces all planned notifications with [reminders].
  Future<void> schedule(List<Reminder> reminders);
}

/// Without it, for example in tests, there are no reminders.
final notificationsProvider = Provider<Notifications?>((ref) => null);
