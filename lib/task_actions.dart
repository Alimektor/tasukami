import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/quick_panel.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_form.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

final taskActionsProvider = Provider<TaskActions>(TaskActions.new);

/// What the user can do with tasks on any page: opens forms and shows messages.
class TaskActions {
  final Ref _ref;

  const TaskActions(this._ref);

  TaskListNotifier get _tasks => _ref.read(taskListProvider.notifier);

  Messenger get _messenger => _ref.read(messengerProvider);

  BuildContext get _context => _ref.read(navigatorKeyProvider).currentContext!;

  Texts get _texts => Texts.of(_context);

  void showError(String? message) {
    if (message != null) _messenger.show(message);
  }

  Future<void> toggle(TaskEntry entry) async =>
      showError(await _tasks.toggle(entry));

  /// Opens the way to add tasks that is chosen in the settings.
  void addTask() {
    switch (_ref.read(settingsProvider).of(AppSettings.addTasksWith)) {
      case AddTasksWith.quickPanel:
        _showSheet((context) => QuickPanel(onSave: _tasks.add));
      case AddTasksWith.taskForm:
        _showSheet(
          (context) => TaskForm(onSave: (task) => _tasks.add('$task')),
          hasHandle: true,
        );
    }
  }

  void openForm(TaskEntry entry) => _showSheet(
    (context) => TaskForm(
      task: entry.task,
      onSave: (task) => _tasks.edit(entry, '$task'),
      onDelete: () => delete(entry),
    ),
    hasHandle: true,
  );

  void editText(TaskEntry entry) => _showSheet(
    (context) => QuickPanel(
      line: entry.line,
      onSave: (line) => _tasks.edit(entry, line),
    ),
  );

  Future<String?> delete(TaskEntry entry) async {
    final error = await _tasks.remove(entry);
    if (error == null) {
      _messenger.show(
        _texts.taskDeleted,
        onUndo: () async => showError(await _tasks.add(entry.line)),
      );
    }
    return error;
  }

  void _showSheet(WidgetBuilder builder, {bool hasHandle = false}) =>
      showModalBottomSheet<void>(
        context: _context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: hasHandle,
        builder: builder,
      );
}
