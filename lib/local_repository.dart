import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

final localRepositoryProvider = Provider<LocalRepository>(LocalRepository.new);

/// The repository with tasks on this device, and how to forget it.
class LocalRepository {
  final Ref _ref;

  const LocalRepository(this._ref);

  /// Whether tasks may be only on this device. It is also `true` if that is
  /// unknown, for example if the repository is damaged.
  Future<bool> hasUnsentTasks() async {
    try {
      final files = await _ref.read(filesProvider.future);
      final git = _ref.read(gitBackendProvider);
      final root = p.dirname(files.todo);
      if (!await repositoryOf(files).exists()) return true;
      final names = [
        for (final path in [files.todo, files.done])
          p.relative(path, from: root),
      ];
      return await git.hasChanges(root, names) ||
          await git.headOf(root) != await git.upstreamOf(root);
    } catch (_) {
      return true;
    }
  }

  /// Removes the repository, so another one can be connected. Nothing is sent.
  /// With [deletesTasks], also empties files with tasks and removes their
  /// copies.
  ///
  /// It does not open the repository, so it works even if that is damaged.
  Future<void> disconnect({required bool deletesTasks}) async {
    if (!_ref.read(isPrivateDirectoryProvider)) {
      throw StateError('The repository belongs to the user');
    }
    final sync = _ref.read(syncProvider.notifier);
    await sync.suspendFor(() async {
      final files = await _ref.read(filesProvider.future);
      // The config goes first, so it never refers to a missing repository.
      await sync.setEnabled(false);
      final repository = repositoryOf(files);
      if (await repository.exists()) await repository.delete(recursive: true);
      if (deletesTasks) {
        await _deleteTasks(files);
        // Actions with deleted tasks cannot be undone.
        _ref.invalidate(taskStoreProvider);
        _ref.invalidate(archiveStoreProvider);
      }
    });
  }

  /// Files stay, but empty: without them, examples would be added again.
  static Future<void> _deleteTasks(TaskFiles files) async {
    for (final path in [files.todo, files.done]) {
      final store = FileTaskStore.fromPath(path);
      final text = await store.read();
      if (text != null && !await store.replace(text, '')) {
        throw const SyncException('Tasks are being changed. Try again');
      }
      final copy = RegExp(
        '^${RegExp.escape(p.basename(path))}(\\.\\d+)?\\.bak\$',
      );
      final directory = Directory(p.dirname(path));
      if (!await directory.exists()) continue;
      await for (final other in directory.list(followLinks: false)) {
        if (other is File && copy.hasMatch(p.basename(other.path))) {
          await other.delete();
        }
      }
    }
  }
}
