import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/error_message.dart';
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/libgit2_backend.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_events.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

/// The last commits of the repository with tasks, the newest first. They are
/// read again after synchronization.
final lastCommitsProvider = FutureProvider.autoDispose<List<GitCommit>>((
  ref,
) async {
  ref.watch(syncProvider.select((info) => info.syncedAt));
  final files = await ref.watch(filesProvider.future);
  // On desktop, the file can be a link to a repository.
  final file = File(files.todo);
  if (!await file.exists()) return const [];
  final todo = await file.resolveSymbolicLinks();
  final root = await ref.watch(gitBackendProvider).rootOf(p.dirname(todo));
  return root == null ? const [] : Libgit2Backend.lastCommits(root, 5);
}, retry: neverRetry);

/// The state of synchronization since the application was started. It is not an
/// error to be [isOffline].
typedef SyncInfo = ({
  bool isRunning,
  DateTime? syncedAt,
  bool isOffline,
  String? error,
});

final syncProvider = NotifierProvider<SyncNotifier, SyncInfo>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncInfo> {
  static const SyncInfo _initial = (
    isRunning: false,
    syncedAt: null,
    isOffline: false,
    error: null,
  );

  Timer? _timer;

  @override
  SyncInfo build() {
    ref.onDispose(() => _timer?.cancel());
    ref.read(taskEventsProvider).onChanged = onChanged;
    // Waiting changes are not sent if the user has just turned that off.
    ref.listen(
      settingsProvider.select((settings) => settings.of(AppSettings.syncMode)),
      (_, mode) {
        if (mode != SyncMode.automatically) _timer?.cancel();
      },
    );
    return _initial;
  }

  SyncMode get _mode => ref.read(settingsProvider).of(AppSettings.syncMode);

  bool get _isWaiting => _timer?.isActive ?? false;

  /// Is called when the application is opened again. On a computer, that is
  /// every time its window becomes active, so waiting changes still wait.
  ///
  /// Old tasks are archived before synchronization, to be in the same commit.
  /// If it is not configured, they are archived here.
  Future<void> onOpened() async {
    final isOn = await _isOn();
    if (!ref.mounted) return;
    if (isOn == false) {
      try {
        await ref.read(taskListProvider.future);
      } catch (_) {
        return; // The error is shown instead of the list.
      }
      // An error is shown when the user archives tasks with the button.
      if (ref.mounted) await ref.read(taskListProvider.notifier).archiveOld();
      return;
    }
    if (_isWaiting) return;
    if (_mode != SyncMode.manually) await _syncIfOn();
  }

  /// Is `null` if the config is wrong. The error is shown in the side menu.
  Future<bool?> _isOn() async {
    try {
      return (await ref.read(syncProvidersProvider.future)).isNotEmpty;
    } catch (_) {
      return null;
    }
  }

  /// Is called after every change of tasks. Changes are sent together, in one
  /// commit, when the interval since the first of them ends.
  void onChanged() {
    if (_mode != SyncMode.automatically) return;
    final interval = ref.read(settingsProvider).of(AppSettings.syncInterval);
    // The shortest interval starts again, so it does not divide a series.
    if (_isWaiting && interval != SyncInterval.seconds) return;
    _timer?.cancel();
    _timer = Timer(interval.duration, _syncIfOn);
  }

  /// Is called when the application is hidden. A phone can close it at any
  /// moment, so changes are sent now. On a computer it continues to work, and
  /// it is hidden even when another window covers it.
  Future<void> onHidden() async {
    final isPhone = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    if (isPhone) await _sendWaiting();
  }

  /// Is called before the application is closed on a computer. It does not wait
  /// for a slow network: changes stay in the file and are sent next time.
  Future<void> onExit() =>
      _sendWaiting().timeout(const Duration(seconds: 5), onTimeout: () {});

  Future<void> _sendWaiting() async {
    if (_isWaiting) await _syncIfOn();
  }

  Future<void> _syncIfOn() async {
    if (await _isOn() != true || !ref.mounted) return;
    if (state.isRunning) return onChanged();
    await sync();
  }

  /// Sends and receives tasks. Changes of tasks wait until it ends.
  ///
  /// Returns a message for the user if it failed, or `null` otherwise.
  Future<String?> sync() async {
    if (state.isRunning) return null;
    _timer?.cancel();
    state = (
      isRunning: true,
      syncedAt: state.syncedAt,
      isOffline: false,
      error: null,
    );
    String? error;
    var isOffline = false;
    try {
      final providers = await ref.read(syncProvidersProvider.future);
      await ref.read(taskListProvider.future);
      final tasks = ref.read(taskListProvider.notifier);
      // Tasks are sent even if they could not be archived.
      if (providers.isNotEmpty) error = await tasks.archiveOld();
      for (final provider in providers) {
        await tasks.sync(provider);
      }
      // Other devices can change shared filters. A problem with them is shown
      // in the settings, because tasks are synchronized.
      if (ref.mounted) await ref.read(savedFiltersProvider.notifier).refresh();
    } catch (failure) {
      error = messageOf(failure);
      isOffline = failure is OfflineException;
    }
    if (ref.mounted) {
      state = (
        isRunning: false,
        syncedAt: error == null ? DateTime.now() : state.syncedAt,
        isOffline: isOffline,
        error: isOffline ? null : error,
      );
    }
    return error;
  }

  /// Writes providers to the config.
  Future<void> setEnabled(bool isEnabled) async {
    await TasukamiConfig.saveSyncProviders(
      await ref.read(environmentProvider.future),
      [if (isEnabled) 'git'],
    );
    ref.invalidate(syncProvidersProvider);
    ref.invalidate(hasRepositoryProvider);
  }

  /// Runs [action], which changes the repository. Synchronization does not start
  /// until it ends, and its state is forgotten.
  ///
  /// Throws a [SyncException] if synchronization is running.
  Future<void> suspendFor(Future<void> Function() action) async {
    if (state.isRunning) {
      throw const SyncException('Wait until synchronization ends');
    }
    _timer?.cancel();
    state = (isRunning: true, syncedAt: null, isOffline: false, error: null);
    try {
      await action();
    } finally {
      state = _initial;
      ref.invalidate(hasRepositoryProvider);
    }
  }
}
