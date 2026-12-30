import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/main.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/settings_menu.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami/version.dart';
import 'package:tasukami_git/tasukami_git.dart';

void main() {
  late Directory home;
  late SharedPreferencesWithCache preferences;

  setUp(() async {
    home = Directory.systemTemp.createTempSync('tasukami_settings_');
    File(p.join(home.path, '.config', 'tasukami', 'config.toml'))
      ..createSync(recursive: true)
      ..writeAsStringSync("# Mine\ntodo_file = '~/a.txt'\n");
    File(p.join(home.path, 'a.txt')).writeAsStringSync('First\n');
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

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester);
  }

  testWidgets('changes the theme and remembers it', (tester) async {
    await open(tester);
    expect(modeOf(tester), ThemeMode.system);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await settle(tester);
    await tap(tester, 'Appearance');
    await tap(tester, 'Theme');
    await tap(tester, 'Dark');
    expect(modeOf(tester), ThemeMode.dark);

    await open(tester);
    expect(modeOf(tester), ThemeMode.dark);
  });

  testWidgets('finds settings, also advanced ones', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await settle(tester);
    final search = find.byKey(const ValueKey('settings search'));

    await tester.enterText(search, 'token');
    await settle(tester);
    expect(find.text('Token for HTTPS'), findsOneWidget);

    await tester.enterText(search, 'nothing like this');
    await settle(tester);
    expect(find.text('Nothing found'), findsOneWidget);

    await tester.enterText(search, 'all tabs');
    await settle(tester);
    await tap(tester, 'Tab Labels');
    expect(find.text('Advanced'), findsOneWidget);
    await tap(tester, 'Tab Labels');
    await tap(tester, 'All Tabs');
    expect(find.text('Advanced · 1 changed'), findsOneWidget);
  });

  testWidgets('changes the font size on all pages', (tester) async {
    await open(tester);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 700);
    addTearDown(tester.view.reset);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TasukamiApp)),
    );
    var previous = 0.0;
    for (final size in TextSize.values) {
      await container
          .read(settingsProvider.notifier)
          .set(AppSettings.textSize, size);
      await settle(tester);
      final height = tester.getSize(find.text('First')).height;
      expect(height, greaterThan(previous), reason: '$size');
      previous = height;
    }
    // Everything must fit with the largest one, or there is an exception.
    for (final tab in [HomeTab.calendar, HomeTab.stats, HomeTab.settings]) {
      container.read(homeTabProvider.notifier).open(tab);
      await settle(tester);
    }
  });

  testWidgets('hides the cat and enlarges the text', (tester) async {
    await open(tester);
    double height() => tester.getSize(find.text('First')).height;
    final before = height();
    expect(tester.getSize(find.byType(Cat)).height, 32);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TasukamiApp)),
    );
    final settings = container.read(settingsProvider.notifier);
    await settings.set(AppSettings.showCat, false);
    await settings.set(AppSettings.textSize, TextSize.large);
    await settle(tester);
    expect(tester.getSize(find.byType(Cat)).height, 0);
    expect(height(), greaterThan(before));
  });

  testWidgets('changes the message of commits', (tester) async {
    File(
      p.join(home.path, '.config', 'tasukami', 'config.toml'),
    ).writeAsStringSync("todo_file = '~/a.txt'\n[sync]\nproviders = ['git']\n");
    await open(tester);
    Future<String> message() async {
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TasukamiApp)),
      );
      final providers = await tester.runAsync(
        () => container.read(syncProvidersProvider.future),
      );
      return (providers!.single as GitSyncProvider).message;
    }

    expect(await message(), 'chore(tasukami): Sync update');
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await settle(tester);
    await tap(tester, 'Synchronization');
    final tile = find.widgetWithText(ListTile, 'Commit Message');
    Future<void> change(String text) async {
      await tester.dragUntilVisible(
        tile,
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await settle(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        text,
      );
      await tester.pump();
      await tap(tester, 'Save');
    }

    await change(' Обновил задачи ');
    expect(find.textContaining('chore(tasukami): Обновил задачи\n'), findsOne);
    expect(await message(), 'chore(tasukami): Обновил задачи');
    expect(preferences.getString('commit_message'), 'Обновил задачи');
    await change('  ');
    expect(await message(), 'chore(tasukami): Sync update');
  });

  testWidgets('the back gesture returns to tasks', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await settle(tester);
    expect(find.text('First'), findsNothing);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('First'), findsOneWidget);
  });

  test('all settings are stored and have different names', () async {
    final keys = [for (final setting in AppSettings.all) setting.key];
    expect(keys.toSet(), hasLength(keys.length));
    for (final key in keys) {
      // One line is right for some of them.
      await preferences.setString(key, 'wrong\nvalue');
    }
    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    final settings = container.read(settingsProvider);
    expect(AppSettings.all.where(settings.isChanged), isEmpty);
  });

  test('no setting is forgotten in the list of stored ones', () {
    final source = File('lib/settings/app_settings.dart').readAsStringSync();
    final declared = RegExp(r'^  static final \w+ =', multiLine: true);
    expect(AppSettings.all, hasLength(declared.allMatches(source).length));
    for (final menu in SettingsMenu.all) {
      expect(AppSettings.all, containsAll(menu.settings));
      expect(AppSettings.all, containsAll(menu.advanced));
    }
  });

  test('the version is the same as in pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsLinesSync(),
      contains(startsWith('version: $version+')),
    );
  });

  testWidgets('shows the privacy policy', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    for (final name in ['About', 'Privacy Policy']) {
      await tester.ensureVisible(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await settle(tester);
    }
    expect(find.text('What is sent'), findsOneWidget);
    expect(find.textContaining('##'), findsNothing);
  });
}
