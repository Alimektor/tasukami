import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tasukami/main.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_store_provider.dart';

void main() {
  late Directory home;
  late File config;
  late SharedPreferencesWithCache preferences;

  setUp(() async {
    home = Directory.systemTemp.createTempSync('tasukami_settings_');
    config = File(p.join(home.path, '.config', 'tasukami', 'config.toml'))
      ..createSync(recursive: true)
      ..writeAsStringSync("# Mine\ntodo_file = '~/a.txt'\n");
    File(p.join(home.path, 'a.txt')).writeAsStringSync('First\n');
    File(p.join(home.path, 'b.txt')).writeAsStringSync('Second\n');
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = await SettingsNotifier.open();
  });
  tearDown(() => home.deleteSync(recursive: true));

  /// Files are read outside of the fake time of the test.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          environmentProvider.overrideWith((ref) => {'HOME': home.path}),
          preferencesProvider.overrideWithValue(preferences),
        ],
        child: const TasukamiApp(),
      ),
    );
    await settle(tester);
  }

  ThemeMode? modeOf(WidgetTester tester) =>
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;

  testWidgets('changes the theme and remembers it', (tester) async {
    await open(tester);
    expect(modeOf(tester), ThemeMode.system);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await tester.tap(find.text('Mocha'));
    await settle(tester);
    expect(modeOf(tester), ThemeMode.dark);

    await open(tester);
    expect(modeOf(tester), ThemeMode.dark);
  });

  testWidgets('changes files', (tester) async {
    await open(tester);
    expect(find.text('First'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    final todo = find.byKey(const ValueKey('todo file'));
    expect(
      tester.widget<TextField>(todo).controller!.text,
      p.join(home.path, 'a.txt'),
    );

    await tester.enterText(todo, 'b.txt');
    await tester.tap(find.text('Use these files'));
    await settle(tester);
    expect(find.textContaining('must be a full path'), findsOneWidget);

    await tester.enterText(todo, '~/b.txt');
    await tester.tap(find.text('Use these files'));
    await settle(tester);
    expect(
      config.readAsStringSync(),
      "# Mine\ntodo_file = '~/b.txt'\ndone_file = '~/DONE.txt'\n",
    );
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('First'), findsNothing);
  });
}
