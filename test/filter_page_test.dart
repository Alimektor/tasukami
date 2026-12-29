import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/filter_page.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  const lines = 'Buy @shop +home\nRead +home\n(A) Call @phone +work\nRest\n';

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tab(WidgetTester tester, String name) => tap(
    tester,
    find.descendant(of: find.byType(TabBar), matching: find.byTooltip(name)),
  );

  Finder box(String name) => find.widgetWithText(CheckboxListTile, name);
  bool isChecked(WidgetTester tester, String name) =>
      tester.widget<CheckboxListTile>(box(name)).value!;

  String query(WidgetTester tester) =>
      containerOf(tester).read(filterProvider).query;

  testWidgets('filters with checkboxes', (tester) async {
    await openApp(tester, tasks: lines);
    await tap(tester, find.byTooltip('Filter'));
    await tap(tester, box('phone'));
    await tap(tester, find.text('Invert'));
    await tab(tester, 'Projects');
    await tap(tester, box('home'));
    await tap(tester, box('work'));
    expect(query(tester), '', reason: 'it is not applied yet');
    await tab(tester, 'Sort');
    await tap(tester, find.text('by Priority'));
    await tap(tester, find.text('Apply'));

    expect(query(tester), '!@phone & (+home | +work) sort by priority');
    expect(find.text('Buy'), findsOneWidget);
    expect(find.text('Call'), findsNothing);
    expect(
      containerOf(tester).read(settingsProvider).of(AppSettings.sorting),
      TaskSorting.due,
      reason: 'only the filter has an order',
    );

    // Any order can be written, also the default one, and removed again.
    for (final (order, text) in [
      ('by Due Date', ' sort by due'),
      ('Default (by Due Date)', ''),
    ]) {
      await tap(tester, find.byTooltip('Filter'));
      await tab(tester, 'Sort');
      await tap(tester, find.text(order));
      await tap(tester, find.text('Apply'));
      expect(query(tester), '!@phone & (+home | +work)$text');
    }
  });

  testWidgets('connects text and checkboxes', (tester) async {
    await openApp(tester, tasks: lines);
    containerOf(tester).read(filterProvider.notifier).setQuery('+HOME | +old');
    await tester.pumpAndSettle();
    await tester.longPress(find.byIcon(Icons.sort));
    await tester.pumpAndSettle();
    await tab(tester, 'Projects');
    expect(isChecked(tester, 'home'), isTrue);
    expect(isChecked(tester, '+old'), isTrue);
    expect(isChecked(tester, 'work'), isFalse);
    await tap(tester, box('home'));
    expect(isChecked(tester, 'home'), isFalse);

    await tab(tester, 'Query');
    final field = find.byKey(const ValueKey('query'));
    expect(tester.widget<TextField>(field).controller!.text, '+old');
    await tester.enterText(field, '+a | today');
    await tester.pumpAndSettle();
    await tab(tester, 'Projects');
    expect(tester.widget<CheckboxListTile>(box('home')).onChanged, isNull);
    await tap(tester, find.text('Edit it in Query'));

    await tester.enterText(field, '(+a');
    await tester.pumpAndSettle();
    expect(find.text('Expected ")"'), findsOneWidget);
    await tab(tester, 'Sort');
    await tap(tester, find.text('by Priority'));
    await tab(tester, 'Query');
    expect(tester.widget<TextField>(field).controller!.text, '(+a');
    final apply = find.widgetWithText(FilledButton, 'Apply');
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);
    await tap(tester, find.byType(CloseButton));
    expect(query(tester), '+HOME | +old');
  });

  testWidgets('keeps the order of the filter', (tester) async {
    await openApp(tester, tasks: lines);
    final container = containerOf(tester);
    container.read(filterProvider.notifier).setQuery('+home sort by file');
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Filter'));
    await tab(tester, 'Projects');
    expect(isChecked(tester, 'home'), isTrue);
    await tap(tester, box('work'));
    await tab(tester, 'Sort');
    await tap(tester, find.text('by Priority'));
    await tap(tester, find.text('Apply'));
    expect(query(tester), '(+home | +work) sort by priority');
    expect(
      container.read(settingsProvider).of(AppSettings.sorting),
      TaskSorting.due,
      reason: 'only the filter has changed',
    );

    // Without conditions, the order stays.
    await tap(tester, find.byTooltip('Filter'));
    await tab(tester, 'Projects');
    await tap(tester, box('home'));
    await tap(tester, box('work'));
    await tap(tester, find.text('Apply'));
    expect(query(tester), 'sort by priority');
  });

  testWidgets('is added to the chosen filter', (tester) async {
    final config = MemoryTaskStore("[filters]\nWork = '+work sort by file'\n");
    await openApp(tester, tasks: lines, config: config);
    final container = containerOf(tester);
    container.read(chosenPinProvider.notifier).choose(Pin.filter('Work'));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Filter'));
    await tap(tester, box('phone'));
    await tab(tester, 'Sort');
    expect(find.text('Default (by File Order)'), findsOneWidget);
    await tap(tester, find.text('by Priority'));
    await tap(tester, find.text('Apply'));
    expect(query(tester), '@phone sort by priority');
    expect(
      container.read(currentFilterProvider)!.query,
      '+work & @phone sort by priority',
    );
    expect(config.text, "[filters]\nWork = '+work sort by file'\n");
  });

  testWidgets('can hide the button', (tester) async {
    await openApp(tester, tasks: lines);
    await changeSetting(tester, AppSettings.showFilterButton, false);
    expect(find.byTooltip('Filter'), findsNothing);
    await tester.longPress(find.byIcon(Icons.sort));
    await tester.pumpAndSettle();
    expect(find.byType(FilterPage), findsOneWidget);
  });
}
