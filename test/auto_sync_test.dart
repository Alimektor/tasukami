import 'dart:ui' show AppExitResponse;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/paw_checkbox.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

class FakeSync implements SyncProvider {
  int count = 0;
  Object? error;
  void Function()? onSync;

  @override
  Future<SyncStatus> sync() async {
    count++;
    onSync?.call();
    if (error case final error?) throw error;
    return const SyncStatus.synced();
  }

  @override
  String get id => 'fake';

  @override
  Future<SyncStatus> status() async => const SyncStatus.synced();
}

void main() {
  late FakeSync sync;
  setUp(() => sync = FakeSync());

  final hidden = find.byTooltip('Open filters');
  final failed = find.byTooltip('Open filters. Synchronization has failed.');

  testWidgets('sends several changes together', (tester) async {
    await openApp(tester, tasks: 'A\nB\n', sync: sync);
    expect(sync.count, 1, reason: 'the application is opened');
    await changeSetting(tester, AppSettings.syncInterval, SyncInterval.seconds);

    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pump(const Duration(seconds: 3));
    expect(sync.count, 1);
    await tester.pump(SyncInterval.seconds.duration);
    expect(sync.count, 2);
  });

  testWidgets('sends changes once in an interval', (tester) async {
    await openApp(tester, tasks: 'A\nB\n', sync: sync);
    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pump(const Duration(minutes: 10));
    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pump(const Duration(minutes: 4));
    expect(sync.count, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(sync.count, 2, reason: 'the second change did not move the time');
    await tester.pump(const Duration(hours: 2));
    expect(sync.count, 2, reason: 'there are no new changes');
  });

  testWidgets('waits on a computer until the application is closed', (
    tester,
  ) async {
    await openApp(tester, tasks: 'A\n', sync: sync);
    await tester.tap(find.byType(PawCheckbox));
    await tester.pumpAndSettle();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pumpAndSettle();
    }
    expect(sync.count, 1, reason: 'the user only used another window');
    expect(await tester.binding.handleRequestAppExit(), AppExitResponse.exit);
    expect(sync.count, 2);
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('sends changes when the application is hidden', (tester) async {
    await openApp(tester, tasks: 'A\n', sync: sync);
    await tester.tap(find.byType(PawCheckbox));
    await tester.pump(const Duration(milliseconds: 100));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    expect(sync.count, 2);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(sync.count, 3);
  });

  testWidgets('does not send waiting changes in another mode', (tester) async {
    for (final mode in [SyncMode.manually, SyncMode.whenOpened]) {
      sync.count = 0;
      await openApp(tester, tasks: 'A\n', sync: sync);
      await changeSetting(tester, AppSettings.syncMode, SyncMode.automatically);
      final count = sync.count;
      await tester.tap(find.byType(PawCheckbox));
      await tester.pumpAndSettle();
      await changeSetting(tester, AppSettings.syncMode, mode);
      await tester.pump(const Duration(hours: 2));
      expect(sync.count, count, reason: '$mode');
    }
  });

  testWidgets('does nothing by itself if it is manual', (tester) async {
    await openApp(tester, tasks: 'A\n', sync: sync);
    await changeSetting(tester, AppSettings.syncMode, SyncMode.manually);
    await tester.tap(find.byType(PawCheckbox));
    await tester.pump(const Duration(minutes: 1));
    expect(sync.count, 1);
    await tester.tap(hidden);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Synchronize'));
    await tester.pumpAndSettle();
    expect(sync.count, 2);
    expect(find.text('Synchronized'), findsOneWidget);
  });

  group('archives old tasks', () {
    String date(int days) {
      final now = DateTime.now();
      return '${TaskDate(DateTime(now.year, now.month, now.day - days))}';
    }

    final today = 'x ${date(0)} Today\n';
    final yesterday = 'x ${date(1)} Yesterday\n';
    final week = 'x ${date(7)} Week\n';
    final month = 'x ${date(30)} Month\n';
    final tasks = 'A\n$today$yesterday$week${month}x Unknown\n';

    Future<void> reopen(WidgetTester tester) async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('without synchronization, in any mode', (tester) async {
      for (final (value, left, moved) in [
        (AutoArchive.never, tasks, null),
        (AutoArchive.month, 'A\n$today$yesterday$week', '${month}x Unknown\n'),
        (AutoArchive.week, 'A\n$today$yesterday', '$week${month}x Unknown\n'),
        (
          AutoArchive.nextDay,
          'A\n$today',
          '$yesterday$week${month}x Unknown\n',
        ),
      ]) {
        final archive = MemoryTaskStore();
        final store = await openApp(tester, tasks: tasks, archive: archive);
        await changeSetting(tester, AppSettings.syncMode, SyncMode.manually);
        await changeSetting(tester, AppSettings.autoArchive, value);
        await reopen(tester);
        expect(store.text, left, reason: '$value');
        expect(archive.text, moved, reason: '$value');
        expect(find.byType(SnackBar), findsNothing);
        final list = containerOf(tester).read(taskListProvider.notifier);
        expect(list.lastAction, isNull, reason: 'the user did not do this');
      }
    });

    testWidgets('before synchronization, once', (tester) async {
      final archive = MemoryTaskStore();
      final store = await openApp(
        tester,
        tasks: tasks,
        archive: archive,
        sync: sync,
      );
      await changeSetting(tester, AppSettings.syncMode, SyncMode.manually);
      await changeSetting(tester, AppSettings.autoArchive, AutoArchive.nextDay);
      await reopen(tester);
      expect(store.text, tasks, reason: 'it waits for synchronization');

      String? sent;
      sync.onSync = () => sent = store.text;
      await changeSetting(tester, AppSettings.syncMode, SyncMode.automatically);
      await reopen(tester);
      expect(sent, 'A\n$today');
      expect(archive.text, '$yesterday$week${month}x Unknown\n');
      final count = sync.count;
      await tester.pump(const Duration(hours: 2));
      expect(sync.count, count, reason: 'it is not a new change');
    });
  });

  testWidgets('shows an error in the menu, but not without a network', (
    tester,
  ) async {
    sync.error = const OfflineException('failed to resolve address');
    await openApp(tester, tasks: 'A\n', sync: sync);
    expect(find.byType(SnackBar), findsNothing);
    expect(hidden, findsOneWidget);
    await tester.tap(hidden);
    await tester.pumpAndSettle();
    expect(find.textContaining('No network'), findsOneWidget);

    sync.error = const SyncException('Access denied');
    await tester.tap(find.widgetWithText(ListTile, 'Synchronize'));
    await tester.pumpAndSettle();
    expect(find.text('Access denied'), findsNWidgets(2));
    expect(failed, findsOneWidget);
  });

  test('recognizes problems with a network', () {
    for (final (message, isNetwork) in [
      ('failed to resolve address for github.com: No address', true),
      ('failed to connect to a.b: Connection refused', true),
      ('failed to authenticate SSH session', false),
      ('repository not found', false),
    ]) {
      expect(isNetworkFailure(message), isNetwork, reason: message);
    }
  });
}
