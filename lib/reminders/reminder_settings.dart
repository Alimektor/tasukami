import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/reminders/reminders_provider.dart';

/// Explains what the system lets the application do.
class ReminderSettings extends ConsumerWidget {
  const ReminderSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final notifications = ref.watch(notificationsProvider);
    final access = ref.watch(remindersProvider);
    final reminders = ref.read(remindersProvider.notifier);
    final (icon, text, label, action) = switch (access) {
      null => (
        Icons.notifications_off_outlined,
        texts.notificationsUnknown,
        null,
        null,
      ),
      _ when notifications!.needsOpenApp => (
        Icons.info_outline,
        texts.notificationsNeedApp,
        null,
        null,
      ),
      (isAllowed: false, isExact: _) => (
        Icons.notifications_off_outlined,
        texts.notificationsDenied,
        texts.openSystemSettings,
        reminders.openSettings,
      ),
      (isAllowed: _, isExact: false) => (
        Icons.notifications_outlined,
        texts.notificationsInexact,
        texts.allowExact,
        reminders.allowExact,
      ),
      _ => (
        Icons.notifications_outlined,
        texts.notificationsAllowed,
        null,
        null,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          spacing: 16,
          children: [
            Icon(icon),
            Expanded(child: Text(text)),
          ],
        ),
        if (label != null)
          FilledButton.tonal(onPressed: action, child: Text(label)),
      ],
    );
  }
}
