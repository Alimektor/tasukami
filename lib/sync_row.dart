import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_actions.dart';

/// Shows the state of synchronization. A tap starts it, or sets it up.
class SyncRow extends ConsumerWidget {
  const SyncRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final providers = ref.watch(syncProvidersProvider);
    final info = ref.watch(syncProvider);
    final isOn = providers.value?.isNotEmpty ?? false;
    final error = providers.hasError ? messageOf(providers.error!) : info.error;
    final syncedAt = info.syncedAt;
    final (icon, state) = switch (info) {
      _ when error != null => (Icons.sync_problem, error),
      _ when !isOn => (Icons.sync_disabled, texts.syncIsOff),
      _ when info.isRunning => (Icons.sync, texts.synchronizing),
      _ when info.isOffline => (Icons.cloud_off, texts.syncOffline),
      _ when syncedAt != null => (
        Icons.sync,
        texts.syncTime(TimeOfDay.fromDateTime(syncedAt).format(context)),
      ),
      _ => (Icons.sync, texts.syncNotYetShort),
    };
    return ListTile(
      dense: true,
      leading: info.isRunning
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          : Icon(icon, color: error == null ? null : theme.colorScheme.error),
      title: Text(texts.synchronize, style: theme.textTheme.bodyLarge),
      subtitle: Text(
        state,
        style: theme.textTheme.bodySmall?.copyWith(
          color: error == null
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.error,
        ),
      ),
      onTap: info.isRunning ? null : ref.read(taskActionsProvider).sync,
    );
  }
}
