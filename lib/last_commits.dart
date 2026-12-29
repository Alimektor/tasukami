import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// The last commits of the repository, so the user sees what was sent and
/// received.
class LastCommits extends ConsumerWidget {
  const LastCommits({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final commits = ref.watch(lastCommitsProvider);
    if (commits.hasError) {
      return Text(
        messageOf(commits.error!),
        style: TextStyle(color: theme.colorScheme.error),
      );
    }
    final last = commits.value ?? const [];
    if (last.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            Texts.of(context).lastCommits,
            style: theme.textTheme.titleSmall,
          ),
        ),
        for (final (:id, :title, :author, :time) in last)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.commit),
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                '${dateLabel(context, TaskDate(time))}, '
                    '${TimeOfDay.fromDateTime(time).format(context)}',
                author,
                id.substring(0, 7),
              ].join(' · '),
            ),
          ),
      ],
    );
  }
}
