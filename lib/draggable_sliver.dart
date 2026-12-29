import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// A list whose items are moved with a long tap.
///
/// A long tap without a movement calls [onHold]. So items must not have their
/// own long tap, but should have it in [Semantics].
class DraggableSliver extends StatefulWidget {
  final int itemCount;

  /// Every item must have a key.
  final IndexedWidgetBuilder itemBuilder;

  final ValueChanged<int> onHold;

  /// Gets the old index and the new one, when the item is already removed.
  final ReorderCallback onMove;

  const DraggableSliver({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.onHold,
    required this.onMove,
  });

  @override
  State<DraggableSliver> createState() => _DraggableSliverState();
}

class _DraggableSliverState extends State<DraggableSliver> {
  /// The item under the finger until the finger moves.
  int? _held;
  Offset _movement = Offset.zero;

  void _start(int index) {
    Feedback.forLongPress(context);
    _held = index;
    _movement = Offset.zero;
  }

  void _track(PointerEvent event) {
    if (_held == null || event is! PointerMoveEvent) return;
    _movement += event.delta;
    if (_movement.distance > kTouchSlop) _held = null;
  }

  void _end() {
    final held = _held;
    _held = null;
    if (held != null) widget.onHold(held);
  }

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_track);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_track);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverReorderableList(
    itemCount: widget.itemCount,
    itemBuilder: (context, index) {
      final item = widget.itemBuilder(context, index);
      return ReorderableDelayedDragStartListener(
        key: item.key,
        index: index,
        child: item,
      );
    },
    proxyDecorator: (child, index, animation) => Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      child: child,
    ),
    onReorderStart: _start,
    onReorderEnd: (_) => _end(),
    onReorderItem: widget.onMove,
  );
}
