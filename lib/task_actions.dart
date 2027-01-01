import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/calendar_provider.dart';
import 'package:tasukami/celebration.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/quick_panel.dart';
import 'package:tasukami/reminders/reminders_provider.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/sync_setup_page.dart';
import 'package:tasukami/tag_filter.dart';
import 'package:tasukami/tags_sheet.dart';
import 'package:tasukami/task_choices.dart';
import 'package:tasukami/task_edit.dart';
import 'package:tasukami/task_form.dart';
import 'package:tasukami/tag_order.dart';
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
    if (_hasUndo) {
      _messenger.show(message, onUndo: () => undo(action));
    }
    return null;
  }

  Future<void> undo(TaskAction action) async => showError(await _undo(action));

  Future<String?> _undo(TaskAction action) =>
      _tasks.undo(action, onUndone: () => _selection.onUndone(action));

  Future<void> undoLast() async {
    final action = _tasks.lastAction;
    if (action == null) return;
    final error = await _undo(action);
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
      case TaskGesture.select:
        _selection.start(entry);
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

  SelectionNotifier get _selection => _ref.read(selectionProvider.notifier);

  List<TaskEntry> get _selected => [...?_ref.read(selectionProvider)?.entries];

  /// Changes selected tasks as one action. They stay selected if the user has
  /// not turned this off.
  Future<void> _changeSelected(
    TaskItem Function(TaskItem task) change, {
    required List<TaskEntry> entries,
  }) async {
    final isKept = _ref.read(settingsProvider).of(AppSettings.keepSelection);
    if (!isKept) _selection.close();
    final error = await _change(
      () => _tasks.changeAll(
        entries,
        change,
        onChanged: isKept
            ? (changed) => _selection.onChanged(changed, _tasks.lastAction)
            : null,
      ),
      _texts.tasksChanged(entries.length),
    );
    showError(error);
    if (error == null && entries.any((e) => change(e.task).time != null)) {
      unawaited(_ref.read(remindersProvider.notifier).ask());
    }
  }

  /// Completes selected tasks. If all of them are completed, returns them.
  Future<void> completeSelected() async {
    final entries = _selected;
    final pending = entries.pending.toList();
    _selection.close();
    if (pending.isEmpty) {
      final error = await _change(
        () => _tasks.uncompleteAll(entries),
        _texts.tasksReturned(entries.length),
      );
      return showError(error);
    }
    final error = await _change(
      () => _tasks.completeAll(pending),
      _texts.tasksCompleted(pending.length),
    );
    showError(error);
    if (error == null) _ref.read(completionEffectProvider.notifier).play();
  }

  void changeSelectedDates() => _chooseForSelected(
    (onChange) => DateChoices(task: TaskItem.parse(''), onChange: onChange),
  );

  void changeSelectedTimes() =>
      _chooseForSelected((onChange) => TimeChoices(onChange: onChange));

  void changeSelectedPriorities() => _chooseForSelected(
    (onChange) => PriorityChoices(task: TaskItem.parse(''), onChange: onChange),
  );

  void changeSelectedEstimates() => _chooseForSelected(
    (onChange) => EstimateChoices(task: TaskItem.parse(''), onChange: onChange),
  );

  void _chooseForSelected(Widget Function(ChangeTask onChange) build) {
    final entries = _selected;
    _showSheet(
      (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: build((change) {
            Navigator.pop(context);
            _changeSelected(change, entries: entries);
          }),
        ),
      ),
      hasHandle: true,
    );
  }

  void changeSelectedTags() {
    final entries = _selected;
    _showSheet(
      (context) => TagsSheet(
        tasks: [for (final entry in entries) entry.task],
        onSave: (added, removed) => _changeSelected(
          (task) => task.withTags(add: added, remove: removed),
          entries: entries,
        ),
      ),
      hasHandle: true,
    );
  }

  Future<void> deleteSelected() async {
    final entries = _selected;
    final texts = _texts;
    if (!_hasUndo &&
        !await _confirm(texts.deleteTasks(entries.length), texts.delete)) {
      return;
    }
    _selection.close();
    final error = await _change(
      () => _tasks.removeAll(entries),
      texts.tasksDeleted(entries.length),
    );
    showError(error);
  }

  bool get _hasUndo => _ref.read(settingsProvider).of(AppSettings.undoMessages);

  Future<String?> _add(List<String> lines) =>
      _save(lines, () => _tasks.addAll(lines), _texts.tasksAdded(lines.length));

  Future<String?> _edit(TaskEntry entry, String line) =>
      _save([line], () => _tasks.edit(entry, line), _texts.taskChanged);

  /// The first task with time is a good moment to ask about notifications.
  Future<String?> _save(
    List<String> lines,
    Future<String?> Function() change,
    String message,
  ) async {
    final error = await _change(change, message);
    if (error == null &&
        lines.any((line) => TaskItem.parse(line).time != null)) {
      unawaited(_ref.read(remindersProvider.notifier).ask());
    }
    return error;
  }

  void openMenu(TaskEntry entry) => _showSheet(
    (context) => TaskMenu(
      task: entry.task,
      onChanged: (task) async => showError(await _edit(entry, '$task')),
      onSelect: () => _selection.start(entry),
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
    if (error == null) {
      _ref.read(pinsProvider.notifier).rename(Pin(tag), Pin(name));
      _ref.read(chosenPinProvider.notifier).rename(Pin(tag), Pin(name));
      _ref.read(tagOrderProvider.notifier).rename(tag, name);
    }
    final filter = _ref.read(filterProvider);
    if (error == null && filter.query.trim() == conditionOf(tag)) {
      _ref.read(filterProvider.notifier).setQuery(conditionOf(name));
    }
    return error;
  }

  void pin(Pin pin) {
    if (!_ref.read(pinsProvider.notifier).add(pin)) {
      showError(_texts.tooManyPins(PinsNotifier.max));
    }
  }

  void unpin(Pin pin) {
    final before = _ref.read(pinsProvider);
    final pins = _ref.read(pinsProvider.notifier)..remove(pin);
    _messenger.show(
      _texts.unpinned(pin.name),
      onUndo: () async {
        if (pins.add(pin)) pins.reorder(before);
      },
    );
  }

  Future<void> moveFilter(int from, int to) async =>
      showError(await _ref.read(savedFiltersProvider.notifier).move(from, to));

  Future<void> deleteFilter(SavedFilter filter) async {
    final saved = _ref.read(savedFiltersProvider.notifier);
    final filters =
        _ref.read(savedFiltersProvider).value ?? const <SavedFilter>[];
    final names = [for (final other in filters) other.name];
    final error = await saved.remove(filter.name);
    if (error != null) return showError(error);
    _messenger.show(
      _texts.filterDeleted(filter.name),
      onUndo: () async => showError(
        await saved.save(filter.name, filter.query) ??
            await saved.reorder(names),
      ),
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
  /// In the calendar, a new task is for the chosen day.
  void addTask() {
    final due = _ref.read(homeTabProvider) == HomeTab.calendar
        ? _ref.read(calendarDayProvider)
        : null;
    final template = TaskItem.parse(due == null ? '' : 'due:$due');
    switch (_ref.read(settingsProvider).of(AppSettings.addTasksWith)) {
      case AddTasksWith.quickPanel:
        _showSheet(
          (context) => QuickPanel(
            template: template,
            onSave: (text) => _add(linesOf(text)),
          ),
        );
      case AddTasksWith.taskForm:
        _showSheet(
          (context) =>
              TaskForm(template: template, onSave: (task) => _add(['$task'])),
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
    if (!_hasUndo && !await _confirm(texts.deleteTask, texts.delete)) {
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
