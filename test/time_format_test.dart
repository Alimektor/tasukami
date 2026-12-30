import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  const twentyFour = TimeFormat.twentyFourHours;

  testWidgets('shows time in the chosen format', (tester) async {
    const lines = 'Call due:2099-01-05 time:18:00\nLunch time:13:30\n';
    final store = await openApp(tester, tasks: lines);
    // Without sections, dates are only in the task.
    await changeSetting(tester, AppSettings.sorting, TaskSorting.file);

    for (final layout in TaskLayout.values) {
      await changeSetting(tester, AppSettings.taskLayout, layout);
      await changeSetting(
        tester,
        AppSettings.timeFormat,
        TimeFormat.twelveHours,
      );
      expect(find.textContaining('6:00 PM'), findsOneWidget);
      expect(find.textContaining('1:30 PM'), findsOneWidget);
      expect(find.textContaining('time:'), findsNothing);
      await changeSetting(tester, AppSettings.timeFormat, twentyFour);
      expect(find.textContaining('18:00'), findsOneWidget);
      expect(find.textContaining('13:30'), findsOneWidget);
      expect(find.textContaining('PM'), findsNothing);
    }

    await changeSetting(tester, AppSettings.sorting, TaskSorting.time);
    expect(find.text('18:00 · 1'), findsOneWidget);
    expect(store.text, lines);
  });

  testWidgets('does not use the format of the system', (tester) async {
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openApp(tester, tasks: 'Lunch time:13:30\n');
    expect(find.textContaining('1:30 PM'), findsOneWidget);
  });

  testWidgets('chooses time in the chosen format', (tester) async {
    final store = await openApp(
      tester,
      tasks: 'Lunch due:2099-01-05 time:13:30\n',
    );
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Lunch'));
    await tap(find.widgetWithText(InputChip, '1:30 PM'));
    expect(find.text('PM'), findsOneWidget);
    await tap(find.text('AM'));
    await tap(find.text('OK'));
    expect(find.widgetWithText(InputChip, '1:30 AM'), findsOneWidget);
    await tap(find.text('Save'));
    expect(store.text, 'Lunch due:2099-01-05 time:01:30\n');

    await changeSetting(tester, AppSettings.timeFormat, twentyFour);
    await tap(find.text('Lunch'));
    await tap(find.widgetWithText(InputChip, '01:30'));
    expect(find.text('AM'), findsNothing);
  });

  testWidgets('shows time of settings in the chosen format', (tester) async {
    await openApp(tester, tasks: 'Read\n');
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('settings search')),
      'summary time',
    );
    await tester.pumpAndSettle();
    expect(find.text('9:00 AM'), findsOneWidget);
    await changeSetting(tester, AppSettings.timeFormat, twentyFour);
    expect(find.text('09:00'), findsOneWidget);
  });
}
