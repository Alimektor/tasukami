import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Tasks from DONE.txt, the last completed ones first.
final archiveProvider = FutureProvider.autoDispose<List<TaskEntry>>((
  ref,
) async {
  // Moving tasks changes both files.
  ref.watch(taskListProvider);
  final store = await ref.watch(archiveStoreProvider.future);
  final service = await TaskService.open(store);
  // The file has them in the order of moving, which is better for equal dates.
  return service.entries.reversed.toList().sortedByCompletionDate(
    ascending: false,
  );
}, retry: neverRetry);
