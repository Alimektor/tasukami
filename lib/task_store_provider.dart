import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tasukami/config.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

/// Where tasks are stored. Tests override it with a `MemoryTaskStore`.
///
/// This is the same file as in `tasu` on desktop, and TODO.txt in the private
/// directory of the application on mobile.
final taskStoreProvider = FutureProvider<TaskStore>((ref) async {
  if (Platform.isMacOS || Platform.isLinux || Platform.isWindows) {
    return FileTaskStore.fromPath(todoPathOf(Platform.environment));
  }
  final directory = await getApplicationSupportDirectory();
  return FileTaskStore.fromPath('${directory.path}/TODO.txt');
}, retry: neverRetry);

/// Turns off automatic retries of Riverpod: an invalid config or a merge
/// conflict must be fixed by the user first.
Duration? neverRetry(int retryCount, Object error) => null;
