import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/examples.dart';
import 'package:tasukami/main.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Opens the application with [tasks] on a screen of a phone.
Future<MemoryTaskStore> openApp(
  WidgetTester tester, {
  String? tasks,
  MemoryTaskStore? config,
  MemoryTaskStore? shared,
  MemoryTaskStore? archive,
  SyncProvider? sync,
  Notifications? notifications,
  bool isFirstStart = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(420, 900);
  addTearDown(tester.view.reset);
  final store = MemoryTaskStore(tasks);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        taskStoreProvider.overrideWith((ref) => store),
        syncProvidersProvider.overrideWith((ref) => [?sync]),
        notificationsProvider.overrideWithValue(notifications),
        if (!isFirstStart)
          firstTasksProvider.overrideWithValue(() async => const []),
        archiveStoreProvider.overrideWith(
          (ref) => archive ?? MemoryTaskStore(),
        ),
        configStoreProvider.overrideWith((ref) => config ?? MemoryTaskStore()),
        // Files of the user are never read.
        sharedStoreProvider.overrideWith((ref) => shared),
      ],
      child: const TasukamiApp(),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(TasukamiApp)));

Future<void> changeSetting<T>(
  WidgetTester tester,
  Setting<T> setting,
  T value,
) async {
  await containerOf(tester).read(settingsProvider.notifier).set(setting, value);
  await tester.pumpAndSettle();
}
