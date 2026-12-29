import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Adds swipes, a long tap and a right click to a task. What they do is chosen
/// in the settings, but a right click always opens the menu.
class TaskGestures extends ConsumerWidget {
  final TaskEntry entry;
  final Widget child;

  const TaskGestures({super.key, required this.entry, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(selectionProvider.select((state) => state != null))) {
      return child;
    }
    final right = ref.setting(AppSettings.swipeRight);
    final left = ref.setting(AppSettings.swipeLeft);
    final long = ref.setting(AppSettings.longTap);
    void perform(TaskGesture gesture) =>
        ref.read(taskActionsProvider).perform(gesture, entry);
    final texts = Texts.of(context);

    return Semantics(
      // A swipe is difficult with a screen reader.
      customSemanticsActions: {
        for (final gesture in {right, left, long, TaskGesture.openMenu})
          if (gesture != TaskGesture.nothing)
            CustomSemanticsAction(label: gesture.label(texts)): () =>
                perform(gesture),
      },
      child: GestureDetector(
        onLongPress: long == TaskGesture.nothing
            ? null
            : () {
                Feedback.forLongPress(context);
                perform(long);
              },
        onSecondaryTap: () => perform(TaskGesture.openMenu),
        child: Dismissible(
          key: ValueKey(entry),
          direction: switch ((right, left)) {
            (TaskGesture.nothing, TaskGesture.nothing) => DismissDirection.none,
            (_, TaskGesture.nothing) => DismissDirection.startToEnd,
            (TaskGesture.nothing, _) => DismissDirection.endToStart,
            _ => DismissDirection.horizontal,
          },
          dismissThresholds: const {
            DismissDirection.startToEnd: 0.25,
            DismissDirection.endToStart: 0.25,
          },
          // The action changes the list itself, so the task always returns.
          confirmDismiss: (direction) async {
            perform(direction == DismissDirection.startToEnd ? right : left);
            return false;
          },
          background: _SwipeBackground(right, Alignment.centerLeft),
          secondaryBackground: _SwipeBackground(left, Alignment.centerRight),
          child: child,
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  final TaskGesture gesture;
  final Alignment alignment;

  const _SwipeBackground(this.gesture, this.alignment);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Icon(
            gesture.icon,
            color: gesture == TaskGesture.delete
                ? scheme.error
                : scheme.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}

/// Keeps edges of the screen free from swipes on tasks: the system uses them to
/// go back.
class EdgeGuard extends StatelessWidget {
  final Widget child;

  const EdgeGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.systemGestureInsetsOf(context);
    return Stack(
      children: [
        child,
        for (final isLeft in [true, false])
          Positioned(
            top: 0,
            bottom: 0,
            left: isLeft ? 0 : null,
            right: isLeft ? null : 0,
            width: isLeft ? insets.left : insets.right,
            // Wins against swipes below, but lets taps through.
            child: RawGestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              gestures: {
                HorizontalDragGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      HorizontalDragGestureRecognizer
                    >(
                      HorizontalDragGestureRecognizer.new,
                      (recognizer) => recognizer.onStart = (_) {},
                    ),
              },
            ),
          ),
      ],
    );
  }
}
