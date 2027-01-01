import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/local_repository.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_store_provider.dart';

/// Forgets the repository to connect another one, or deletes all tasks if there
/// is no repository.
///
/// It is empty on desktop, where the user can change files without it.
class DisconnectButton extends ConsumerWidget {
  /// Is called after the repository is removed.
  final VoidCallback? onDone;

  const DisconnectButton({super.key, this.onDone});

  Future<void> _ask(
    BuildContext context,
    WidgetRef ref, {
    required bool hasRepository,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = Texts.of(context);
    final repository = ref.read(localRepositoryProvider);
    final hasUnsent = await repository.hasUnsentTasks();
    if (!context.mounted) return;
    final deletesTasks = await showDialog<bool>(
      context: context,
      builder: (context) => _DisconnectDialog(
        hasRepository: hasRepository,
        hasUnsentTasks: hasUnsent,
      ),
    );
    if (deletesTasks == null) return;
    String message;
    try {
      await repository.disconnect(deletesTasks: deletesTasks);
      message = hasRepository ? texts.disconnected : texts.allTasksDeleted;
    } catch (error) {
      message = messageOf(error);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (context.mounted) onDone?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isPrivateDirectoryProvider)) return const SizedBox.shrink();
    final hasRepository = ref.watch(hasRepositoryProvider).value;
    if (hasRepository == null) return const SizedBox.shrink();
    final isRunning = ref.watch(syncProvider.select((info) => info.isRunning));
    final texts = Texts.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        onPressed: isRunning
            ? null
            : () => _ask(context, ref, hasRepository: hasRepository),
        child: Text(hasRepository ? texts.disconnect : texts.deleteAllTasks),
      ),
    );
  }
}

/// Returns whether to delete tasks, or `null` if it is cancelled.
class _DisconnectDialog extends StatefulWidget {
  final bool hasRepository;
  final bool hasUnsentTasks;

  const _DisconnectDialog({
    required this.hasRepository,
    required this.hasUnsentTasks,
  });

  @override
  State<_DisconnectDialog> createState() => _DisconnectDialogState();
}

class _DisconnectDialogState extends State<_DisconnectDialog> {
  late bool _deletesTasks = !widget.hasRepository;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final error = Theme.of(context).colorScheme.error;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.hasRepository
            ? texts.disconnectQuestion
            : texts.deleteAllTasksQuestion,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (widget.hasRepository) ...[
            Text(texts.disconnectHelp),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _deletesTasks,
              onChanged: (value) => setState(() => _deletesTasks = value!),
              title: Text(texts.alsoDeleteTasks),
              subtitle: Text(texts.alsoDeleteTasksHelp),
            ),
          ] else
            Text(texts.alsoDeleteTasksHelp),
          if (_deletesTasks && widget.hasUnsentTasks)
            Text(texts.unsentTasks, style: TextStyle(color: error)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: error),
          onPressed: () => Navigator.pop(context, _deletesTasks),
          child: Text(
            widget.hasRepository ? texts.disconnect : texts.deleteAllTasks,
          ),
        ),
      ],
    );
  }
}
