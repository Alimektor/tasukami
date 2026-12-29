import 'package:material_ui/material_ui.dart';
import 'package:tasukami/held_tasks.dart';

/// Smoothly removes [child] from a list when [isLeaving] becomes true.
class Leaving extends StatelessWidget {
  final bool isLeaving;
  final Widget child;

  const Leaving({super.key, required this.isLeaving, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder(
      tween: Tween(end: isLeaving ? 0.0 : 1.0),
      duration: HeldTasksNotifier.leaveTime,
      curve: Curves.easeInOut,
      builder: (context, value, child) => value == 1
          ? child!
          : ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: value,
                child: Opacity(opacity: value, child: child),
              ),
            ),
      child: child,
    );
  }
}
