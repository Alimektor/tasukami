import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/task_actions.dart';

/// Pinned filters, and the chosen one if it is not pinned. A tap turns a filter
/// on or off, a long tap unpins it.
class PinsRow extends ConsumerWidget {
  const PinsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pins = [
      for (final (:pin, query: _) in ref.watch(pinnedFiltersProvider)) pin,
    ];
    final chosen = ref.watch(chosenFilterProvider)?.pin;
    final hasOther = chosen != null && !pins.contains(chosen);
    if (pins.isEmpty && !hasOther) return const SizedBox.shrink();
    final texts = Texts.of(context);

    Widget chip(Pin pin) => FilterChip(
      avatar: pin == chosen
          ? null
          : Icon(switch (pin.id[0]) {
              '+' => Icons.folder_outlined,
              '@' => Icons.alternate_email,
              _ => Icons.bookmark_outline,
            }),
      label: Text(pin.name),
      selected: pin == chosen,
      onSelected: (isOn) =>
          ref.read(chosenPinProvider.notifier).choose(isOn ? pin : null),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        spacing: 8,
        children: [
          if (hasOther) chip(chosen),
          for (final pin in pins)
            Semantics(
              onLongPressHint: texts.unpin,
              child: GestureDetector(
                onLongPress: () => ref.read(taskActionsProvider).unpin(pin),
                onSecondaryTap: () => ref.read(taskActionsProvider).unpin(pin),
                child: chip(pin),
              ),
            ),
        ],
      ),
    );
  }
}
