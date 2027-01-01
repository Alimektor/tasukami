import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_events.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// The list as it was before tasks were completed, so that they stay in their
/// places for a moment. [leaving] are tasks that are disappearing from there.
typedef HeldTasks = ({List<TaskGroup> sections, Set<TaskEntry> leaving});

final heldTasksProvider = NotifierProvider<HeldTasksNotifier, HeldTasks?>(
  HeldTasksNotifier.new,
);

/// Sections to show now.
final shownSectionsProvider = Provider<List<TaskGroup>>(
  (ref) =>
      ref.watch(heldTasksProvider)?.sections ?? ref.watch(sectionsProvider),
);

class HeldTasksNotifier extends Notifier<HeldTasks?> {
  static const holdTime = Duration(seconds: 1);
  static const leaveTime = Duration(milliseconds: 250);

  Timer? _timer;

  @override
  HeldTasks? build() {
    ref.onDispose(() => _timer?.cancel());
    ref.read(taskEventsProvider)
      ..onCompleted = hold
      ..onUpdated = release;
    ref.listen(settingsProvider, (_, _) => release());
    ref.listen(currentFilterProvider, (_, _) => release());
    return null;
  }

  /// Keeps completed tasks in the places of those that they were before.
  /// [completed] has the old ones as keys. Must be called before the list is
  /// changed.
  void hold(Map<TaskEntry, TaskEntry> completed) {
    final List<TaskGroup> sections =
        state?.sections ?? ref.read(sectionsProvider);
    state = (
      sections: [
        for (final section in sections)
          (
            title: section.title,
            entries: [
              for (final entry in section.entries) completed[entry] ?? entry,
            ],
          ),
      ],
      leaving: const {},
    );
    _timer?.cancel();
    _timer = Timer(holdTime, _leave);
  }

  void _leave() {
    final held = state;
    if (held == null) return;
    // Those that are already in the last section stay there.
    state = (
      sections: held.sections,
      leaving: {
        for (final (:title, :entries) in held.sections)
          if (title.kind != TaskGroupKind.done) ...entries.completed,
      },
    );
    _timer = Timer(leaveTime, release);
  }

  /// Shows the current list at once.
  void release() {
    _timer?.cancel();
    if (state != null) state = null;
  }
}
