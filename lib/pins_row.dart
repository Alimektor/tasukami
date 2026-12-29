import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/task_actions.dart';

/// Pinned filters. A tap turns a filter on or off, a long tap unpins it.
class PinsRow extends ConsumerWidget {
  const PinsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pins = ref.watch(pinnedFiltersProvider);
    if (pins.isEmpty) return const SizedBox.shrink();
    final texts = Texts.of(context);
    final current = ref.watch(filterProvider).query.trim();
    final filter = ref.read(filterProvider.notifier);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        spacing: 8,
        children: [
          for (final (:pin, :query) in pins)
            Semantics(
              onLongPressHint: texts.unpin,
              child: GestureDetector(
                onLongPress: () => ref.read(taskActionsProvider).unpin(pin),
                onSecondaryTap: () => ref.read(taskActionsProvider).unpin(pin),
                child: FilterChip(
                  avatar: current == query
                      ? null
                      : Icon(switch (pin.id[0]) {
                          '+' => Icons.folder_outlined,
                          '@' => Icons.alternate_email,
                          _ => Icons.bookmark_outline,
                        }),
                  label: Text(pin.name),
                  selected: current == query,
                  onSelected: (isOn) => filter.setQuery(isOn ? query : ''),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
