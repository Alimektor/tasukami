import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

/// Shares saved filters with other devices and shows whether it is done.
class ShareSettingsTile extends ConsumerWidget {
  const ShareSettingsTile({super.key});

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    SharedSettings settings,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = Texts.of(context);
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.shareSettingsQuestion),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(texts.shareSettingsHelp(settings.name)),
            if (settings.moved.isNotEmpty)
              Text(settings.moved.map((name) => '• $name').join('\n')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(texts.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.share),
          ),
        ],
      ),
    );
    if (isConfirmed != true) return;
    final error = await ref.read(savedFiltersProvider.notifier).share(settings);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? texts.settingsShared)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final shared = ref.watch(sharedSettingsProvider);
    final state = shared.value;
    if (state == null && !shared.hasError) return const SizedBox.shrink();
    final settings = state?.settings;
    final problems = [
      if (shared.hasError) messageOf(shared.error!),
      ...?state?.warnings,
    ];
    final canShare =
        settings != null && (!settings.exists || settings.moved.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.devices),
          title: Text(texts.shareSettings),
          subtitle: settings == null
              ? null
              : Text(
                  !settings.exists
                      ? texts.settingsNotShared
                      : settings.moved.isEmpty
                      ? texts.settingsAreShared
                      : texts.settingsCanBeShared(settings.moved.length),
                ),
          onTap: canShare ? () => _share(context, ref, settings) : null,
        ),
        if (problems.isNotEmpty)
          Text(
            problems.join('\n'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
