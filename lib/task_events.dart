import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Says what has happened to tasks and saved filters to those who depend on
/// them. They set functions here, so that these files do not import each other.
class TaskEvents {
  /// Tasks or shared filters were changed here and can be sent.
  void Function()? onChanged;

  /// Tasks were completed: new ones by old ones. Is called before [onUpdated].
  void Function(Map<TaskEntry, TaskEntry> completed)? onCompleted;

  /// The list is about to change for another reason.
  void Function()? onUpdated;
}

final taskEventsProvider = Provider<TaskEvents>((ref) => TaskEvents());
