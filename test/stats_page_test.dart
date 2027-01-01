import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  final today = TaskDate(DateTime.now());

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String tasks, {String? done}) async {
    await openApp(tester, tasks: tasks, archive: MemoryTaskStore(done));
    await tap(tester, find.byIcon(Icons.insert_chart_outlined));
  }

  String query(WidgetTester tester) =>
      containerOf(tester).read(filterProvider).query;

  testWidgets('says whether tasks fit', (tester) async {
    await open(
      tester,
      'A due:$today est:20h\nB due:$today\nC est:1h\nx $today D\n',
      done: 'x $today E\n',
    );
    // The answer for the week depends on the day of the week.
    expect(find.text('Days that do not fit'), findsOneWidget);
    expect(find.textContaining('Today: 21 h (+5 h)'), findsOneWidget);
    Finder number(String label, String value) => find.descendant(
      of: find.widgetWithText(Card, label),
      matching: find.text(value),
    );
    expect(number('Done', '2'), findsOneWidget);
    expect(number('Left', '2'), findsOneWidget);

    await tap(tester, find.textContaining('1 task without an estimate'));
    expect(containerOf(tester).read(homeTabProvider), HomeTab.tasks);
    expect(query(tester), startsWith('!est:* & due before:'));
    expect(find.text('B').hitTestable(), findsOneWidget);
    expect(find.text('A').hitTestable(), findsNothing);
  });

  testWidgets('opens tasks of a bar', (tester) async {
    await open(tester, 'A due:$today\nOld due:2020-01-01\nC\n');
    containerOf(tester)
        .read(chosenPinProvider.notifier)
        .choose(const Pin('+a'));
    await tester.pumpAndSettle();
    await tap(tester, find.bySemanticsLabel(RegExp(r': 2 h of 16 h$')).first);
    expect(query(tester), '(overdue | due:$today)');
    expect(containerOf(tester).read(chosenPinProvider), isNull);
    expect(find.text('Old').hitTestable(), findsOneWidget);
    expect(find.text('A').hitTestable(), findsOneWidget);
  });

  testWidgets('changes the period', (tester) async {
    await open(tester, 'A due:$today\n');
    await tap(tester, find.text('Year'));
    expect(find.text('Dec'), findsOneWidget);
    await tap(tester, find.byTooltip('Previous'));
    expect(find.text('It fits'), findsNothing);
    expect(find.text('Time of completed tasks'), findsOneWidget);
    await tap(tester, find.text('Month'));
    expect(tester.takeException(), isNull);
    await tap(tester, find.widgetWithText(TextButton, 'Today'));
    expect(find.text('It fits'), findsOneWidget);
  });

  testWidgets('has a message without tasks', (tester) async {
    await open(tester, '');
    expect(find.text('Nothing to count yet'), findsOneWidget);
  });

  testWidgets('changes the rate', (tester) async {
    await open(tester, 'A due:$today est:3h\n');
    await tap(tester, find.byIcon(Icons.settings_outlined));
    await tap(tester, find.widgetWithText(ListTile, 'Stats'));
    await tap(tester, find.text('Task Rate'));
    await tester.enterText(find.byType(TextFormField), '25h');
    await tap(tester, find.text('Save'));
    expect(find.byType(AlertDialog), findsOneWidget, reason: 'over 24 hours');
    await tester.enterText(find.byType(TextFormField), '2h');
    await tap(tester, find.text('Save'));
    expect(find.textContaining('2 h'), findsOneWidget);
    expect(
      containerOf(tester).read(settingsProvider).of(AppSettings.taskRate),
      const Duration(hours: 2),
    );
  });

  group('shared settings', () {
    Future<void> enterRate(WidgetTester tester, String text) async {
      await tap(tester, find.byIcon(Icons.settings_outlined));
      await tap(tester, find.widgetWithText(ListTile, 'Stats'));
      await tap(tester, find.text('Task Rate'));
      await tester.enterText(find.byType(TextFormField), text);
      await tap(tester, find.text('Save'));
    }

    testWidgets('have the rate for all devices', (tester) async {
      final shared = MemoryTaskStore("[stats]\nrate = '5:00'\n");
      await openApp(tester, tasks: 'A due:$today est:3h\n', shared: shared);
      await tap(tester, find.byIcon(Icons.insert_chart_outlined));
      expect(find.textContaining('5 h'), findsWidgets);

      await enterRate(tester, '2h');
      expect(shared.text, "[stats]\nrate = '2:00'\n");
      expect(find.textContaining('2 h'), findsOneWidget);
    });

    testWidgets('are not changed if the file is wrong', (tester) async {
      final shared = MemoryTaskStore('[stats\n');
      await openApp(tester, tasks: 'A due:$today est:3h\n', shared: shared);
      await enterRate(tester, '2h');
      expect(shared.text, '[stats\n');
      expect(find.textContaining('Invalid shared settings'), findsOneWidget);
      expect(find.textContaining('16 h'), findsOneWidget);
    });
  });
}
