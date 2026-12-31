import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  const lines = 'Buy @shop\nRead +home\nCall +home\nx Done\n';
  late MemoryTaskStore store;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> start(WidgetTester tester) async {
    store = await openApp(tester, tasks: lines);
    await tester.longPress(find.text('Buy'));
    await tester.pumpAndSettle();
  }

  Set<String>? selected(WidgetTester tester) =>
      containerOf(tester)
          .read(selectionProvider)
          ?.entries
          .map((entry) => entry.task.content.value)
          .toSet();

  testWidgets('selects tasks with taps and all at once', (tester) async {
    await start(tester);
    expect(selected(tester), {'Buy'});
    await tester.drag(find.text('Read'), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(store.text, lines, reason: 'swipes do not work');

    await tap(tester, find.text('Read'));
    expect(selected(tester), {'Buy', 'Read'});
    await tap(tester, find.byTooltip('Select all'));
    expect(selected(tester), {'Buy', 'Read', 'Call'});
    await tap(tester, find.byTooltip('Select all'));
    expect(selected(tester), {'Buy', 'Read'});

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(selected(tester), isNull);
    expect(store.text, lines);
  });

  testWidgets('has space for the number on a narrow phone', (tester) async {
    store = await openApp(
      tester,
      tasks: [for (var i = 0; i < 25; i++) 'Task $i\n'].join(),
    );
    tester.view.physicalSize = const Size(360, 700);
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Task 1'));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Select all'));
    final number = tester.renderObject<RenderParagraph>(find.text('25'));
    expect(number.didExceedMaxLines, isFalse);
    expect(number.size.width, greaterThanOrEqualTo(32));
    expect(find.byTooltip('Delete').hitTestable(), findsOneWidget);
  });

  testWidgets('a right click opens the menu', (tester) async {
    store = await openApp(tester, tasks: lines);
    await tester.tap(find.text('Buy'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(selected(tester), isNull);
    await tap(tester, find.text('Select'));
    expect(selected(tester), {'Buy'});
  });

  testWidgets('changes all tasks with one undo', (tester) async {
    final today = TaskDate(DateTime.now());
    for (final (tooltip, choice, expected) in [
      ('Due date', 'Today', 'Buy @shop due:$today\nRead +home due:$today\n'),
      ('Estimate', '30 min', 'Buy @shop est:0:30\nRead +home est:0:30\n'),
      ('Estimate', '5 min', 'Buy @shop est:0:05\nRead +home est:0:05\n'),
      ('Priority', 'B', '(B) Buy @shop\n(B) Read +home\n'),
      ('Delete', null, 'Call +home\nx Done\n'),
      ('Complete', null, 'x $today Buy @shop\nx $today Read +home\n'),
    ]) {
      await start(tester);
      await tap(tester, find.text('Read'));
      await tap(tester, find.byTooltip(tooltip));
      if (choice != null) await tap(tester, find.text(choice));
      if (choice == 'Today') await tap(tester, find.text('Skip'));
      expect(store.text, startsWith(expected));
      final isKept = !{'Delete', 'Complete'}.contains(tooltip);
      expect(selected(tester), isKept ? {'Buy', 'Read'} : isNull);
      await tap(tester, find.text('Undo'));
      expect(store.text, lines);
      expect(selected(tester), isKept ? {'Buy', 'Read'} : isNull);
    }
  });

  testWidgets('asks for time after a date', (tester) async {
    final today = TaskDate(DateTime.now());
    const old = 'Buy due:2099-01-02 time:18:00\nRead\n';
    store = await openApp(tester, tasks: old);
    await tester.longPress(find.text('Buy'));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Select all'));

    await tap(tester, find.byTooltip('Due date'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Today'));
    expect(store.text, old, reason: 'the date and time are one change');
    await tap(tester, find.text('OK'));
    expect(
      store.text,
      'Buy due:$today time:09:00\nRead due:$today time:09:00\n',
    );
    await tap(tester, find.text('Undo'));
    expect(store.text, old);

    await tap(tester, find.byTooltip('Due date'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Today'));
    await tap(tester, find.text('Skip'));
    expect(store.text, 'Buy due:$today time:18:00\nRead due:$today\n');

    await tap(tester, find.byTooltip('Due date'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'No date'));
    expect(store.text, 'Buy\nRead\n', reason: 'there is nothing to ask');
  });

  testWidgets('changes only time of all tasks', (tester) async {
    final today = TaskDate(DateTime.now());
    store = await openApp(tester, tasks: 'Buy due:2099-01-02\nRead\n');
    await tester.longPress(find.text('Buy'));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Select all'));
    await tap(tester, find.byTooltip('Time'));
    await tap(tester, find.widgetWithText(ActionChip, '6:00 PM'));
    expect(
      store.text,
      'Buy due:2099-01-02 time:18:00\nRead due:$today time:18:00\n',
    );
    expect(selected(tester), {'Buy', 'Read'});

    await tap(tester, find.byTooltip('Time'));
    await tap(tester, find.widgetWithText(ActionChip, 'Other'));
    await tap(tester, find.text('OK'));
    expect(store.text, contains('Buy due:2099-01-02 time:09:00\n'));

    await tap(tester, find.byTooltip('Time'));
    await tap(tester, find.widgetWithText(ActionChip, 'No time'));
    expect(store.text, 'Buy due:2099-01-02\nRead due:$today\n');
  });

  testWidgets('continues with the same tasks', (tester) async {
    await start(tester);
    await tap(tester, find.text('Read'));
    await tap(tester, find.byTooltip('Priority'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'B'));
    await tap(tester, find.byTooltip('Estimate'));
    await tap(tester, find.text('Other'));
    await tester.enterText(find.byType(TextFormField), '45m');
    await tap(tester, find.text('Save'));
    const changed = '(B) Buy @shop est:0:45\n(B) Read +home est:0:45\nCall';
    expect(store.text, startsWith(changed));

    // One of them is not selected anymore, and "Undo" does not return it.
    await tap(tester, find.text('Read'));
    await tap(tester, find.text('Undo'));
    expect(store.text, startsWith('(B) Buy @shop\n(B) Read +home\nCall'));
    expect(selected(tester), {'Buy'});
  });

  testWidgets('distinguishes tasks that become identical', (tester) async {
    store = await openApp(tester, tasks: 'Buy\n(A) Buy\n(C) Buy\n');
    await tester.longPress(find.text('Buy').first);
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Select all'));
    await tap(tester, find.byTooltip('Priority'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'D'));
    expect(store.text, '(D) Buy\n(D) Buy\n(D) Buy\n');
    expect(containerOf(tester).read(selectionProvider)?.entries, hasLength(3));
    await tap(tester, find.text('Undo'));
    expect(store.text, 'Buy\n(A) Buy\n(C) Buy\n');
    expect(containerOf(tester).read(selectionProvider)?.entries, hasLength(3));
  });

  testWidgets('can be closed after every change', (tester) async {
    await start(tester);
    await changeSetting(tester, AppSettings.keepSelection, false);
    await tap(tester, find.byTooltip('Priority'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'B'));
    expect(store.text, startsWith('(B) Buy @shop\n'));
    expect(selected(tester), isNull);
  });

  testWidgets('sets any priority to all tasks', (tester) async {
    await start(tester);
    await tap(tester, find.text('Read'));
    await tap(tester, find.byTooltip('Priority'));
    await tap(tester, find.text('Other'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'F'));
    expect(store.text, startsWith('(F) Buy @shop\n(F) Read +home\n'));
  });

  testWidgets('changes projects and contexts', (tester) async {
    await start(tester);
    await tap(tester, find.text('Read'));
    await tap(tester, find.byTooltip('Projects and contexts'));
    await tap(tester, find.widgetWithText(FilterChip, 'home'));
    await tap(tester, find.text('Save'));
    expect(store.text, startsWith('Buy @shop +home\nRead +home\nCall'));
  });

  testWidgets('uses the keyboard with a mouse', (tester) async {
    store = await openApp(tester, tasks: lines);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tap(tester, find.text('Buy'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(selected(tester), {'Buy'});
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tap(tester, find.text('Call'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(selected(tester), {'Buy', 'Read', 'Call'});
  });
}
