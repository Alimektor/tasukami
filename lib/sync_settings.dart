import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/git_access_fields.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_setup_page.dart';
import 'package:tasukami/task_list_provider.dart';

/// Shows the state of synchronization and turns it on and off.
class SyncSettings extends ConsumerWidget {
  const SyncSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final providers = ref.watch(syncProvidersProvider);
    final info = ref.watch(syncProvider);
    final isEnabled = providers.value?.isNotEmpty ?? false;
    final error = providers.hasError ? messageOf(providers.error!) : info.error;
    final syncedAt = info.syncedAt;

    Future<void> turnOff() async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ref.read(syncProvider.notifier).setEnabled(false);
      } catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(messageOf(error))));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Text(
          !isEnabled
              ? 'Keep tasks in your own Git repository and use them on several '
                    'devices.'
              : info.isRunning
              ? 'Synchronizing'
              : syncedAt == null
              ? 'Git is used. Not synchronized since the start.'
              : 'Git is used. Synchronized at '
                    '${TimeOfDay.fromDateTime(syncedAt).format(context)}.',
        ),
        if (error != null)
          Text(error, style: TextStyle(color: theme.colorScheme.error)),
        if (isEnabled) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: info.isRunning
                    ? null
                    : ref.read(syncProvider.notifier).sync,
                child: const Text('Synchronize'),
              ),
              TextButton(
                onPressed: info.isRunning ? null : turnOff,
                child: const Text('Turn off'),
              ),
            ],
          ),
          const GitAccessFields(),
        ] else
          FilledButton(
            onPressed: providers.isLoading
                ? null
                : () => SyncSetupPage.open(context),
            child: const Text('Set up'),
          ),
      ],
    );
  }
}
