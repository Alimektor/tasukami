import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/side_menu.dart';
import 'package:tasukami/tag_order.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  const lines = "[filters]\nShop = '@shop'\n# Rest\nHome = '@home'\n";
  late MemoryTaskStore config;

  Finder row(String text) => find.descendant(
    of: find.byType(SideMenu),
    matching: find.widgetWithText(ListTile, text),
  );
  Finder chip(String text) => find.widgetWithText(FilterChip, text);

  Future<void> open(WidgetTester tester, {String saved = ''}) async {
    config = MemoryTaskStore('$lines$saved');
    await openApp(
      tester,
      tasks: 'Milk @shop\nRead @home\nCook @home\nx Eggs @shop\n',
      config: config,
    );
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Open filters'));
    await tester.pumpAndSettle();
  }

  Future<void> drag(WidgetTester tester, Finder finder, Offset offset) async {
    final gesture = await tester.startGesture(tester.getCenter(finder));
    await tester.pump(const Duration(milliseconds: 600));
    for (var step = 0; step < 10; step++) {
      await gesture.moveBy(offset / 10);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  void expectRows(WidgetTester tester, List<String> names) {
    final tops = [for (final name in names) tester.getTopLeft(row(name)).dy];
    expect(tops, [...tops]..sort());
  }

  testWidgets('drags filters in the side menu', (tester) async {
    await open(tester, saved: "All = 'all'\n");
    await openMenu(tester);
    expectRows(tester, ['Shop', 'Home', 'All']);
    final height = tester.getSize(row('Shop')).height;
    await drag(tester, row('Shop'), Offset(0, height * 1.2));
    expect(find.byType(BottomSheet), findsNothing);
    expectRows(tester, ['Home', 'Shop', 'All']);
    expect(
      config.text,
      "[filters]\n# Rest\nHome = '@home'\nShop = '@shop'\nAll = 'all'\n",
    );
    await drag(tester, row('All'), Offset(0, -height * 2.2));
    expectRows(tester, ['All', 'Home', 'Shop']);

    // Without a movement, it is the menu, and a tap still works.
    await tester.longPress(row('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Delete'));
    await tester.pumpAndSettle();
    expect(row('Home'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expectRows(tester, ['All', 'Home', 'Shop']);
    await tester.tap(row('Shop'));
    await tester.pumpAndSettle();
    expect(find.text('1 task found'), findsOneWidget);
  });

  testWidgets('returns a filter that can not be moved', (tester) async {
    await open(tester, saved: "Long = '''\n+long'''\n");
    final text = config.text;
    await openMenu(tester);
    final height = tester.getSize(row('Shop')).height;
    await drag(tester, row('Long'), Offset(0, -height * 2.2));
    expect(find.textContaining('Edit the file instead'), findsOneWidget);
    expect(config.text, text);
    expectRows(tester, ['Shop', 'Home', 'Long']);
  });

  testWidgets('sorts filters as in the settings', (tester) async {
    await open(tester, saved: "All = 'all'\nWrong = '('\n");
    await openMenu(tester);
    Finder count(String name, String count) =>
        find.descendant(of: row(name), matching: find.text(count));
    expect(count('Shop', '1'), findsOneWidget);
    expect(count('Home', '2'), findsOneWidget);
    expect(count('All', '4'), findsOneWidget);
    expect(tester.widget<ListTile>(row('Wrong')).trailing, isNull);

    await changeSetting(
      tester,
      AppSettings.filterOrder,
      FilterOrder.alphabetical,
    );
    expectRows(tester, ['All', 'Home', 'Shop', 'Wrong']);
    await changeSetting(tester, AppSettings.filterOrder, FilterOrder.mostTasks);
    expectRows(tester, ['All', 'Home', 'Shop', 'Wrong']);
    await changeSetting(tester, AppSettings.showTagCounts, false);
    expect(count('All', '4'), findsNothing);
    expectRows(tester, ['All', 'Home', 'Shop', 'Wrong']);

    // The order is not from the file, so only the menu is left.
    final text = config.text;
    final height = tester.getSize(row('All')).height;
    await drag(tester, row('All'), Offset(0, height * 2));
    expect(find.widgetWithText(ListTile, 'Rename'), findsOneWidget);
    expect(config.text, text);
  });

  testWidgets('drags pinned filters', (tester) async {
    await open(tester);
    final pins = containerOf(tester).read(pinsProvider.notifier);
    for (final id in [':Shop', '@home', ':Deleted', ':Home']) {
      pins.add(Pin(id));
    }
    await tester.pumpAndSettle();
    List<String> order() => [
      for (final pin in containerOf(tester).read(pinsProvider)) pin.id,
    ];

    final width = tester.getSize(chip('home')).width;
    await drag(tester, chip('Shop'), Offset(width * 1.1, 0));
    expect(order().take(3), ['@home', ':Shop', ':Home']);
    expect(
      tester.getTopLeft(chip('home')).dx,
      lessThan(tester.getTopLeft(chip('Shop')).dx),
    );

    await tester.longPress(chip('Shop'));
    await tester.pumpAndSettle();
    expect(chip('Shop'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(order().take(3), ['@home', ':Shop', ':Home']);
  });

  testWidgets('pinned filters fit with a large font', (tester) async {
    await open(tester);
    containerOf(tester).read(pinsProvider.notifier).add(const Pin(':Shop'));
    await tester.pumpAndSettle();
    final normal = tester.getSize(chip('Shop')).height;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.getSize(chip('Shop')).height, greaterThan(normal));
    expect(tester.takeException(), isNull);
  });

  testWidgets('drags projects and contexts', (tester) async {
    await openApp(tester, tasks: 'A +one @x\nB +two @y\nC +three\nD +three\n');
    await openMenu(tester);
    expectRows(tester, ['one', 'three', 'two', 'x', 'y']);
    final height = tester.getSize(row('one')).height;
    await drag(tester, row('one'), Offset(0, height * 2.2));
    expectRows(tester, ['three', 'two', 'one', 'x', 'y']);
    await drag(tester, row('y'), Offset(0, -height * 1.2));
    expectRows(tester, ['three', 'two', 'one', 'y', 'x']);

    // Without a movement, it is the menu. A new name keeps the place.
    await tester.longPress(row('two'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'zoo');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();
    expectRows(tester, ['three', 'zoo', 'one', 'y', 'x']);

    await changeSetting(tester, AppSettings.tagOrder, TagOrder.alphabetical);
    expectRows(tester, ['one', 'three', 'zoo', 'x', 'y']);
    await changeSetting(tester, AppSettings.tagOrder, TagOrder.mostTasks);
    expectRows(tester, ['three', 'one', 'zoo', 'x', 'y']);
    await changeSetting(tester, AppSettings.tagOrder, TagOrder.dragging);
    expectRows(tester, ['three', 'zoo', 'one', 'y', 'x']);
  });

  testWidgets('a project without tasks keeps its place', (tester) async {
    await openApp(tester, tasks: 'A +one\nB +two\nC +three\n');
    final order = containerOf(tester).read(tagOrderProvider.notifier);
    order.move(['+one', '+three', '+two'], 2, 0);
    order.move(['+two', '+three'], 1, 0);
    expect(containerOf(tester).read(tagOrderProvider), [
      '+three',
      '+one',
      '+two',
    ]);
  });
}
