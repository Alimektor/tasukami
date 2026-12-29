import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/draggable_sliver.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/task_actions.dart';

/// Pinned filters, and the chosen one if it is not pinned. A tap turns a filter
/// on or off, a long tap unpins or moves it.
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

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Stack(
        children: [
          // A list needs a height: it is as high as a chip with any font size.
          const Row(
            children: [
              Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Chip(label: Text('')),
              ),
            ],
          ),
          Positioned.fill(
            child: CustomScrollView(
              scrollDirection: Axis.horizontal,
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(width: 16)),
                if (hasOther)
                  SliverToBoxAdapter(child: _Place(child: chip(chosen))),
                DraggableSliver(
                  itemCount: pins.length,
                  itemBuilder: (context, index) {
                    final pin = pins[index];
                    void unpin() => ref.read(taskActionsProvider).unpin(pin);
                    return Semantics(
                      key: ValueKey(pin.id),
                      onLongPress: unpin,
                      onLongPressHint: texts.unpin,
                      child: GestureDetector(
                        onSecondaryTap: unpin,
                        child: _Place(child: chip(pin)),
                      ),
                    );
                  },
                  onHold: (index) =>
                      ref.read(taskActionsProvider).unpin(pins[index]),
                  onMove: (from, to) => ref
                      .read(pinsProvider.notifier)
                      .reorder(
                        [...pins]
                          ..removeAt(from)
                          ..insert(to, pins[from]),
                      ),
                ),
                const SliverToBoxAdapter(child: SizedBox(width: 8)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the size of a chip in a list, with a space after it.
class _Place extends StatelessWidget {
  final Widget child;

  const _Place({required this.child});

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    child: Padding(padding: const EdgeInsets.only(right: 8), child: child),
  );
}
