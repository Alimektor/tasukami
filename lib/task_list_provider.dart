import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/examples.dart';
import 'package:tasukami/held_tasks.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Tasks in the order of lines in the file.
final taskListProvider =
    AsyncNotifierProvider<TaskListNotifier, List<TaskEntry>>(
      TaskListNotifier.new,
      retry: neverRetry,
    );

/// Projects and contexts of all tasks with their signs, in alphabetical order.
final tagsProvider = Provider<({List<String> projects, List<String> contexts})>(
  (ref) {
    final entries = ref.watch(taskListProvider).value ?? const <TaskEntry>[];
    List<String> collect(Iterable<Object> Function(TaskItem task) tagsOf) => {
      for (final entry in entries)
        for (final tag in tagsOf(entry.task)) '$tag',
    }.toList()..sort();
    return (
      projects: collect((task) => task.projects),
      contexts: collect((task) => task.contexts),
    );
  },
);

/// Changes tasks.
///
/// Methods do not throw. They return a message for the user if a change
/// failed, or `null` otherwise. Call them only when tasks are loaded, except
/// for [refresh].
class TaskListNotifier extends AsyncNotifier<List<TaskEntry>> {
  static const _maxActions = 50;

  final Set<TaskEntry> _toggled = {};
  final List<TaskAction> _actions = [];
  bool _isArchivingOld = false;
  late TaskService _service;

  @override
  Future<List<TaskEntry>> build() async {
    final store = await ref.watch(taskStoreProvider.future);
    _actions.clear();
    _service = await TaskService.open(store, onAction: _remember);
    if (await store.read() == null) await _addExamples();
    return _service.entries;
  }

  Future<void> _addExamples() async {
    try {
      final lines = await ref.read(firstTasksProvider)();
      await _service.addAll(lines.map(TaskItem.parse));
      _actions.clear();
    } catch (_) {
      // The list is simply empty without them.
    }
  }

  /// Removes examples that have not been changed.
  Future<String?> removeExamples() async {
    final examples = state.value?.examples.toList() ?? const [];
    if (examples.isEmpty) return null;
    return _run((service) => service.removeAll(examples));
  }

  void _remember(TaskAction action) {
    // The user has not done this, so "Undo" must not return these tasks.
    if (_isArchivingOld && action.archiveChanges.isNotEmpty) return;
    _actions.add(action);
    if (_actions.length > _maxActions) _actions.removeAt(0);
    ref.read(syncProvider.notifier).onChanged();
  }

  /// The last change, which can be given to [undo].
  TaskAction? get lastAction => _actions.lastOrNull;

  /// Reverts [action]. Tasks that were changed since then stay as they are, and
  /// there is a message about it.
  ///
  /// [onUndone] is called before the list changes, but not after an error.
  Future<String?> undo(TaskAction action, {void Function()? onUndone}) async {
    if (!_actions.remove(action)) return null;
    return _run((service) async {
      final isMoved = action.archiveChanges.isNotEmpty;
      await service.undo(
        action,
        archive: isMoved ? await ref.read(archiveStoreProvider.future) : null,
      );
      onUndone?.call();
    });
  }

  /// Moves completed tasks to the archive.
  Future<String?> archive() => _run(
    (service) async =>
        service.archive(await ref.read(archiveStoreProvider.future)),
  );

  /// Moves tasks to the archive that were completed long ago, if the user has
  /// chosen this in the settings. Those without a date are old too.
  Future<String?> archiveOld() async {
    final days = ref.read(settingsProvider).of(AppSettings.autoArchive).days;
    if (days == null) return null;
    final now = DateTime.now();
    final last = DateTime(now.year, now.month, now.day - days);
    bool isOld(TaskItem task) =>
        !(task.completionDate?.value.isAfter(last) ?? false);
    // Usually there is nothing to move, and then the list does not change.
    final entries = state.value ?? const <TaskEntry>[];
    if (!entries.completed.any((entry) => isOld(entry.task))) return null;
    _isArchivingOld = true;
    try {
      return await _run(
        (service) async => service.archive(
          await ref.read(archiveStoreProvider.future),
          where: isOld,
        ),
      );
    } finally {
      _isArchivingOld = false;
    }
  }

  /// Moves [entry] from the archive back to the list. It stays completed.
  Future<String?> unarchive(TaskEntry entry) => _run(
    (service) async =>
        service.unarchive(await ref.read(archiveStoreProvider.future), [entry]),
  );

  /// Reads tasks again, because another program could change them.
  ///
  /// If they could not be loaded before, also looks for the file again. If
  /// this fails, the error is in the state.
  Future<String?> refresh() async {
    if (state.hasValue) return _run((service) => service.refresh());
    if (state.isLoading) return null;
    ref.invalidate(filesProvider);
    ref.invalidate(taskStoreProvider);
    ref.invalidateSelf();
    return null;
  }

  /// Adds tasks from [lines] in the TODO.txt format: either all or none.
  Future<String?> addAll(Iterable<String> lines) => _run(
    (service) => service.addAll([
      for (final line in lines) TaskItem.parse(resolveDates(line)),
    ]),
  );

  /// Replaces the task of [entry] with the one from [line].
  Future<String?> edit(TaskEntry entry, String line) => _run(
    (service) => service.update(
      entry,
      TaskItem.parse(resolveDates(line, previous: entry.line)),
    ),
  );

  /// Changes all [entries] in the same way, as one action.
  ///
  /// [onChanged] gets new entries by old ones. It is called before the list
  /// changes, but not after an error.
  Future<String?> changeAll(
    Iterable<TaskEntry> entries,
    TaskItem Function(TaskItem task) change, {
    void Function(Map<TaskEntry, TaskEntry> changed)? onChanged,
  }) => _run((service) async {
    final tasks = {for (final entry in entries) entry: change(entry.task)};
    final changed = await service.updateAll(tasks);
    onChanged?.call(Map.fromIterables(tasks.keys, changed));
  });

  Future<String?> removeAll(Iterable<TaskEntry> entries) =>
      _run((service) => service.removeAll(entries));

  Future<String?> completeAll(Iterable<TaskEntry> entries) =>
      _run((service) => _complete(service, entries), keepsHeld: true);

  Future<String?> uncompleteAll(Iterable<TaskEntry> entries) =>
      _run((service) => service.uncompleteAll(entries));

  /// Changes the due date of all [entries] to today.
  Future<String?> moveToToday(Iterable<TaskEntry> entries) {
    final today = TaskDate(DateTime.now());
    return changeAll(entries, (task) => task.withDue(today));
  }

  /// Replaces a project or context in all tasks. Names have signs.
  Future<String?> renameTag(String tag, String name) {
    List<T>? rename<T>(List<T> tags, List<T> renamed) {
      if (!tags.any((other) => '$other' == tag)) return null;
      final result = <String, T>{
        for (final other in tags)
          if ('$other' == tag) name: renamed.single else '$other': other,
      };
      return result.values.toList();
    }

    final renamed = TaskItem.parse(name);
    return _run((service) {
      final changes = <TaskEntry, TaskItem>{};
      for (final entry in service.entries) {
        final task = entry.task;
        final projects = rename(task.projects, renamed.projects);
        final contexts = rename(task.contexts, renamed.contexts);
        if (projects == null && contexts == null) continue;
        changes[entry] = task.copyWith(projects: projects, contexts: contexts);
      }
      return service.updateAll(changes);
    });
  }

  Future<String?> remove(TaskEntry entry) =>
      _run((service) => service.remove(entry));

  /// Completes a pending task or restores a completed one.
  ///
  /// Does nothing if [entry] is being changed or has just been changed here,
  /// e.g., by the first tap of a double one.
  Future<String?> toggle(TaskEntry entry) async {
    if (!state.requireValue.contains(entry)) return null;
    if (!_toggled.add(entry)) return null;
    final isCompleted = entry.task.completion == Completion.completed;
    try {
      if (isCompleted) {
        return await _run((service) => service.uncomplete(entry));
      }
      return await completeAll([entry]);
    } finally {
      _toggled.remove(entry);
    }
  }

  Future<void> _complete(
    TaskService service,
    Iterable<TaskEntry> entries,
  ) async {
    final old = entries.toList();
    final completed = await service.completeAll(old);
    if (!_hasEffect || !ref.mounted) return;
    ref
        .read(heldTasksProvider.notifier)
        .hold(Map.fromIterables(old, completed));
  }

  bool get _hasEffect =>
      ref.read(settingsProvider).of(AppSettings.completionEffect) !=
      CompletionEffectKind.none;

  /// Synchronizes tasks using [provider]. Other changes wait until it ends.
  ///
  /// Unlike other methods, throws an exception if it fails.
  Future<void> sync(SyncProvider provider) => _runOrThrow((service) async {
    final status = await service.sync(provider);
    if (status.state == SyncState.conflict) {
      throw SyncException(
        'Resolve conflicts first: ${status.conflicts.join(', ')}',
      );
    }
  });

  Future<String?> _run(
    Future<void> Function(TaskService service) action, {
    bool keepsHeld = false,
  }) async {
    try {
      await _runOrThrow(action, keepsHeld: keepsHeld);
      return null;
    } catch (error) {
      return messageOf(error);
    }
  }

  Future<void> _runOrThrow(
    Future<void> Function(TaskService service) action, {
    bool keepsHeld = false,
  }) async {
    try {
      await action(_service);
    } on TaskConflictException {
      // Show the current tasks, so that the user can try again.
      try {
        await _service.refresh();
      } catch (_) {
        // The original error is more important.
      }
      rethrow;
    } finally {
      if (ref.mounted) {
        if (!keepsHeld) ref.read(heldTasksProvider.notifier).release();
        state = AsyncData(_service.entries);
      }
    }
  }
}

/// Returns the text of [error] for the user.
String messageOf(Object error) => switch (error) {
  TaskConflictException(:final message) => message,
  ArgumentError(:final message) => 'Invalid task: $message',
  ConfigException(:final message) => message,
  SyncException(:final message, :final cause) =>
    cause is String && cause.isNotEmpty ? '$message ($cause)' : message,
  FormatException(:final message) => message,
  FileSystemException(:final path, :final message, :final osError) =>
    'Cannot access ${path ?? 'a file'}: ${osError?.message ?? message}',
  _ => '$error',
};
