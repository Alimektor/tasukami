import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_task.dart';
import 'package:tasukami/filter_page.dart';
import 'package:tasukami/home_page.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

bool get _isApple =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// Keys with "Ctrl", which is "Cmd" on macOS.
SingleActivator _control(LogicalKeyboardKey key, {bool shift = false}) =>
    SingleActivator(key, control: !_isApple, meta: _isApple, shift: shift);

/// What can be done with the keyboard on the main page.
enum AppShortcut {
  newTask(LogicalKeyboardKey.keyN, plain: LogicalKeyboardKey.keyN),
  search(LogicalKeyboardKey.keyF, plain: LogicalKeyboardKey.slash),
  filter(
    LogicalKeyboardKey.keyF,
    hasShift: true,
    plain: LogicalKeyboardKey.keyF,
  ),
  sync(LogicalKeyboardKey.keyR),
  settings(LogicalKeyboardKey.comma),

  /// In a text field, these two change the text.
  selectAll(LogicalKeyboardKey.keyA, isForText: true),
  undo(LogicalKeyboardKey.keyZ, isForText: true);

  /// Works together with "Ctrl".
  final LogicalKeyboardKey key;
  final bool hasShift;

  /// Works alone, but not while the user types text.
  final LogicalKeyboardKey? plain;
  final bool isForText;

  const AppShortcut(
    this.key, {
    this.hasShift = false,
    this.plain,
    this.isForText = false,
  });

  bool accepts(KeyEvent event, {required bool isTyping}) {
    final keyboard = HardwareKeyboard.instance;
    if (isTyping && isForText) return false;
    if (_control(key, shift: hasShift).accepts(event, keyboard)) return true;
    final plain = this.plain;
    return !isTyping &&
        plain != null &&
        SingleActivator(plain).accepts(event, keyboard);
  }

  /// Adds keys to a [tooltip] on a computer.
  String describe(String tooltip) => switch (defaultTargetPlatform) {
    TargetPlatform.macOS => '$tooltip (${hasShift ? '⇧' : ''}⌘${key.keyLabel})',
    TargetPlatform.linux || TargetPlatform.windows =>
      '$tooltip (Ctrl+${hasShift ? 'Shift+' : ''}${key.keyLabel})',
    _ => tooltip,
  };
}

/// The search field, so that it can be opened with keys.
final searchFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'search');
  ref.onDispose(node.dispose);
  return node;
});

/// Handles [AppShortcut]s and keys for the chosen task.
class ShortcutsHandler extends ConsumerStatefulWidget {
  final Widget child;

  const ShortcutsHandler({super.key, required this.child});

  @override
  ConsumerState<ShortcutsHandler> createState() => _ShortcutsHandlerState();
}

class _ShortcutsHandlerState extends ConsumerState<ShortcutsHandler> {
  final _node = FocusNode(debugLabel: 'shortcuts');

  static const _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
  ];

  TaskActions get _actions => ref.read(taskActionsProvider);

  HomeTabNotifier get _tabs => ref.read(homeTabProvider.notifier);

  SelectionNotifier get _selection => ref.read(selectionProvider.notifier);

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  bool get _isTyping {
    final context = FocusManager.instance.primaryFocus?.context;
    return context != null &&
        (context.widget is EditableText ||
            context.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final action = _actionOf(event);
    if (action == null) return KeyEventResult.ignored;
    action();
    return KeyEventResult.handled;
  }

  VoidCallback? _actionOf(KeyEvent event) {
    final isTyping = _isTyping;
    if (event is KeyDownEvent) {
      for (final shortcut in AppShortcut.values) {
        if (shortcut.accepts(event, isTyping: isTyping)) {
          return () => _perform(shortcut);
        }
      }
      for (final (index, tab) in HomeTab.values.indexed) {
        if (_accepts(_control(_digits[index]), event)) {
          return () => _tabs.open(tab);
        }
      }
    }
    if (_is(event, LogicalKeyboardKey.escape)) return _escapeAction(isTyping);
    if (isTyping || ref.read(homeTabProvider) != HomeTab.tasks) return null;
    return _taskAction(event);
  }

  static bool _accepts(ShortcutActivator activator, KeyEvent event) =>
      activator.accepts(event, HardwareKeyboard.instance);

  static bool _is(KeyEvent event, LogicalKeyboardKey key) =>
      _accepts(SingleActivator(key), event);

  VoidCallback? _escapeAction(bool isTyping) {
    if (isTyping) return _node.requestFocus;
    if (ref.read(selectionProvider) != null) return _selection.close;
    if (ref.read(chosenTaskProvider) != null) {
      return ref.read(chosenTaskNotifierProvider).clear;
    }
    return null;
  }

  VoidCallback? _taskAction(KeyEvent event) {
    for (final (key, step) in [
      (LogicalKeyboardKey.arrowDown, 1),
      (LogicalKeyboardKey.arrowUp, -1),
    ]) {
      if (_is(event, key)) {
        return () {
          _node.requestFocus();
          ref
              .read(chosenTaskNotifierProvider)
              .move(step, current: ref.read(chosenTaskProvider));
        };
      }
    }
    // A focused button is pressed with the same keys.
    final chosen = ref.read(chosenTaskProvider);
    if (chosen == null || !_node.hasPrimaryFocus || event is! KeyDownEvent) {
      return null;
    }
    final isSelecting = ref.read(selectionProvider) != null;
    if (_is(event, LogicalKeyboardKey.space)) {
      return () =>
          isSelecting ? _selection.toggle(chosen) : _actions.toggle(chosen);
    }
    if (_is(event, LogicalKeyboardKey.enter)) {
      return () => _actions.openForm(chosen);
    }
    if (_is(event, LogicalKeyboardKey.delete) ||
        _is(event, LogicalKeyboardKey.backspace)) {
      return () => _delete(chosen, isSelecting: isSelecting);
    }
    return null;
  }

  void _delete(TaskEntry chosen, {required bool isSelecting}) {
    if (!isSelecting) {
      _actions.delete(chosen);
    } else if (ref.read(selectionProvider)!.entries.isNotEmpty) {
      _actions.deleteSelected();
    }
  }

  void _perform(AppShortcut shortcut) {
    switch (shortcut) {
      case AppShortcut.newTask:
        if (ref.read(taskListProvider).hasValue) _actions.addTask();
      case AppShortcut.search:
        _selection.close();
        _tabs.open(HomeTab.tasks);
        // The field can not have focus until its page is visible.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(searchFocusProvider).requestFocus();
        });
      case AppShortcut.filter:
        _tabs.open(HomeTab.tasks);
        FilterPage.open(context);
      case AppShortcut.sync:
        _actions.sync();
      case AppShortcut.settings:
        _tabs.open(HomeTab.settings);
      case AppShortcut.selectAll:
        if (ref.read(homeTabProvider) == HomeTab.tasks) _selection.toggleAll();
      case AppShortcut.undo:
        _actions.undoLast();
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    autofocus: true,
    onKeyEvent: _onKey,
    child: widget.child,
  );
}
