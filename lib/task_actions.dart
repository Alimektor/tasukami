import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/celebration.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/quick_panel.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_setup_page.dart';
import 'package:tasukami/task_form.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_menu.dart';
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

  /// Shows a message with "Undo" if [change] has changed something.
  ///
  /// Returns the error without showing it.
  Future<String?> _change(
    Future<String?> Function() change,
    String message,
  ) async {
    final before = _tasks.lastAction;
    final error = await change();
    final action = _tasks.lastAction;
    if (error != null || action == null || identical(action, before)) {
      return error;
    }
    if (_ref.read(settingsProvider).of(AppSettings.undoMessages)) {
      _messenger.show(message, onUndo: () => undo(action));
    }
    return null;
  }

  Future<void> undo(TaskAction action) async =>
      showError(await _tasks.undo(action));

  Future<void> undoLast() async {
    final action = _tasks.lastAction;
    if (action == null) return;
    final error = await _tasks.undo(action);
    _messenger.show(error ?? _texts.actionUndone);
  }

  void perform(TaskGesture gesture, TaskEntry entry) {
    switch (gesture) {
      case TaskGesture.complete:
        toggle(entry);
      case TaskGesture.editText:
        editText(entry);
      case TaskGesture.openForm:
        openForm(entry);
      case TaskGesture.openMenu:
        openMenu(entry);
      case TaskGesture.delete:
        delete(entry);
      case TaskGesture.nothing:
        break;
    }
  }

  Future<void> toggle(TaskEntry entry) async {
    final isCompleted = entry.task.completion == Completion.completed;
    final before = _tasks.lastAction;
    final error = await _change(
      () => _tasks.toggle(entry),
      isCompleted ? _texts.taskReturned : _texts.taskCompleted,
    );
    showError(error);
    if (!isCompleted && !identical(before, _tasks.lastAction)) {
      _ref.read(completionEffectProvider.notifier).play();
    }
  }

  Future<String?> _add(String line) =>
      _change(() => _tasks.add(line), _texts.taskAdded);

  Future<String?> _edit(TaskEntry entry, String line) =>
      _change(() => _tasks.edit(entry, line), _texts.taskChanged);

  void openMenu(TaskEntry entry) => _showSheet(
    (context) => TaskMenu(
      task: entry.task,
      onChanged: (task) async => showError(await _edit(entry, '$task')),
      onDelete: () => delete(entry),
    ),
    hasHandle: true,
  );

  /// Synchronizes tasks, or opens the setup if there is no repository yet.
  Future<void> sync() async {
    final List<SyncProvider> providers;
    try {
      providers = await _ref.read(syncProvidersProvider.future);
    } catch (error) {
      return showError(messageOf(error));
    }
    if (providers.isEmpty) return _openSyncSetup();
    final error = await _ref.read(syncProvider.notifier).sync();
    showError(error ?? _texts.synchronized);
  }

  Future<void> _openSyncSetup() => SyncSetupPage.open(_context);

  Future<void> moveToToday(Iterable<TaskEntry> entries) async {
    final tasks = entries.toList();
    final error = await _change(
      () => _tasks.moveToToday(tasks),
      _texts.tasksMoved(tasks.length),
    );
    showError(error);
  }

  /// Returns an error message, or `null`.
  Future<String?> renameTag(String tag, String name) async {
    if (name == tag) return null;
    if (name.length < 2 || name.contains(RegExp(r'\s'))) {
      return _texts.invalidName;
    }
    final error = await _change(
      () => _tasks.renameTag(tag, name),
      _texts.tagRenamed(tag.substring(1)),
    );
    final filter = _ref.read(filterProvider);
    if (error == null && filter.query.trim() == tag) {
      _ref.read(filterProvider.notifier).setQuery(name);
    }
    return error;
  }

  Future<void> deleteFilter(SavedFilter filter) async {
    final saved = _ref.read(savedFiltersProvider.notifier);
    final error = await saved.remove(filter.name);
    if (error != null) return showError(error);
    _messenger.show(
      _texts.filterDeleted(filter.name),
      onUndo: () async =>
          showError(await saved.save(filter.name, filter.query)),
    );
  }

  Future<void> archive(int count) async =>
      showError(await _change(_tasks.archive, _texts.tasksArchived(count)));

  /// Returns a task from the archive.
  Future<void> returnTask(TaskEntry entry) async => showError(
    await _change(() => _tasks.unarchive(entry), _texts.taskReturned),
  );

  Future<void> removeExamples() async =>
      showError(await _change(_tasks.removeExamples, _texts.examplesRemoved));

  /// Opens the way to add tasks that is chosen in the settings.
  void addTask() {
    switch (_ref.read(settingsProvider).of(AppSettings.addTasksWith)) {
      case AddTasksWith.quickPanel:
        _showSheet((context) => QuickPanel(onSave: _add));
      case AddTasksWith.taskForm:
        _showSheet(
          (context) => TaskForm(onSave: (task) => _add('$task')),
          hasHandle: true,
        );
    }
  }

  void openForm(TaskEntry entry) => _showSheet(
    (context) => TaskForm(
      task: entry.task,
      onSave: (task) => _edit(entry, '$task'),
      onDelete: () => _delete(entry),
    ),
    hasHandle: true,
  );

  void editText(TaskEntry entry) => _showSheet(
    (context) =>
        QuickPanel(line: entry.line, onSave: (line) => _edit(entry, line)),
  );

  Future<void> delete(TaskEntry entry) async => showError(await _delete(entry));

  /// Asks first if the task can not be returned with a message.
  Future<String?> _delete(TaskEntry entry) async {
    final texts = _texts;
    final hasUndo = _ref.read(settingsProvider).of(AppSettings.undoMessages);
    if (!hasUndo && !await _confirm(texts.deleteTask, texts.delete)) {
      return null;
    }
    return _change(() => _tasks.remove(entry), texts.taskDeleted);
  }

  Future<bool> _confirm(String question, String action) async {
    final isConfirmed = await showDialog<bool>(
      context: _context,
      builder: (context) => AlertDialog(
        title: Text(question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(Texts.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return isConfirmed ?? false;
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
