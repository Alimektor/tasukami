import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/paw_checkbox.dart';
import 'package:tasukami/section_header.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  Future<MemoryTaskStore> open(WidgetTester tester, [String? text]) =>
      openApp(tester, tasks: text);

  final panel = find.byKey(const ValueKey('quick panel'));
  final form = find.byKey(const ValueKey('task text'));

  Future<void> add(WidgetTester tester, String line) async {
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(panel, line);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openDone(WidgetTester tester) async {
    await tester.tap(find.textContaining('Done · '));
    await tester.pumpAndSettle();
  }

  testWidgets('shows an empty list', (tester) async {
    await open(tester);
    expect(find.text('No tasks'), findsOneWidget);
    expect(
      tester.widgetList<Cat>(find.byType(Cat)).map((cat) => cat.mood),
      everyElement(CatMood.asleep),
    );
  });

  testWidgets('adds a task', (tester) async {
    final store = await open(tester);
    await add(tester, '(A) Call mom +family @phone');

    expect(store.text?.trim(), '(A) Call mom +family @phone');
    expect(tester.widget<TextField>(panel).controller!.text, isEmpty);
    await tester.tapAt(const Offset(200, 50)); // Closes the panel.
    await tester.pumpAndSettle();
    expect(find.text('Call mom'), findsOneWidget);
    for (final detail in ['A', '+family', '@phone']) {
      expect(find.text(detail), findsOneWidget);
    }
  });

  testWidgets('adds every line as a task', (tester) async {
    final store = await open(tester, 'Old\n');
    final tomorrow = TaskDate(DateTime.now()).addDays(1);
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(
      panel,
      '(A) Milk @shop\r\n\n  Bread due:tomorrow \n',
    );
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Estimate'));
    await tap(tester, find.widgetWithText(ChoiceChip, '5 min'));
    expect(store.text, 'Old\n');
    await tap(tester, find.text('Add 2'));
    expect(
      store.text,
      'Old\n(A) Milk @shop est:0:05\nBread due:$tomorrow est:0:05\n',
    );
    expect(tester.widget<TextField>(panel).controller!.text, isEmpty);
    expect(find.text('2 tasks added'), findsOneWidget);
    await tester.tapAt(const Offset(200, 50)); // Closes the panel.
    await tester.pumpAndSettle();
    await tap(tester, find.text('Undo'));
    expect(store.text, 'Old\n');
  });

  testWidgets('adds nothing if one line is wrong', (tester) async {
    final store = await open(tester, 'Old\n');
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(panel, 'Milk\nBread due:someday');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Add 2'));
    expect(store.text, 'Old\n');
    expect(find.textContaining('"someday" is not a date'), findsOneWidget);
    expect(
      tester.widget<TextField>(panel).controller!.text,
      'Milk\nBread due:someday',
    );
  });

  testWidgets('keeps the text of a rejected task', (tester) async {
    final store = await open(tester);
    await add(tester, '<<<<<<< x');

    expect(store.text, isNull);
    expect(find.textContaining('Invalid task'), findsOneWidget);
    expect(find.text('<<<<<<< x'), findsOneWidget);
  });

  testWidgets('sorts by due date, completed tasks last', (tester) async {
    await open(tester, 'x Done\nLater due:2099-02-01\nSoon due:2099-01-01\n');

    await openDone(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Soon'), lessThan(top('Later')));
    expect(top('Later'), lessThan(top('Done')));
  });

  testWidgets('completes and restores a task', (tester) async {
    final store = await open(tester, 'Buy milk\n');

    await tester.tap(find.byType(PawCheckbox));
    await tester.pumpAndSettle();
    expect(store.text, 'x ${TaskDate(DateTime.now())} Buy milk\n');

    await tester.tap(find.byType(PawCheckbox));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy milk\n');
  });

  testWidgets('edits a task', (tester) async {
    final store = await open(tester, 'Buy milk\nRead\n');

    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    await tester.enterText(form, 'Buy bread @shop');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy bread @shop\nRead\n');
  });

  testWidgets('changes a priority and a due date', (tester) async {
    final store = await open(tester, 'Buy milk due:2020-01-01 est:5m\n');
    expect(find.textContaining('Overdue'), findsOneWidget);
    expect(find.textContaining('5 min'), findsOneWidget);

    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(ChoiceChip, 'Tomorrow').first);
    await tap(tester, find.text('Skip'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'B'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final tomorrow = TaskDate(DateTime.now()).addDays(1);
    expect(store.text, '(B) Buy milk due:$tomorrow est:5m\n');
    expect(find.textContaining('Tomorrow · 1'), findsOneWidget);
  });

  testWidgets('deletes a task', (tester) async {
    final store = await open(tester, 'Buy milk\nRead\n');

    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.text, 'Read\n');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy milk\nRead\n');
  });

  testWidgets('reports a change by another program', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    store.text = 'Buy bread\n';

    await tester.tap(find.byType(PawCheckbox));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy bread\n');
    expect(find.textContaining('changed or removed'), findsOneWidget);
    expect(find.text('Buy bread'), findsOneWidget);
  });

  testWidgets('can open the list again after an error', (tester) async {
    final store = await open(tester, '<<<<<<< HEAD\n');
    expect(find.textContaining('merge conflict'), findsOneWidget);

    store.text = 'Buy milk\n';
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsOneWidget);
  });

  testWidgets('keeps the text if an edit fails', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();

    await tester.enterText(form, '<<<<<<< x');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid task'), findsOneWidget);

    store.text = 'Buy bread\n';
    await tester.enterText(form, 'Buy milk @shop');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('changed or removed'), findsOneWidget);
    expect(find.text('Buy milk @shop'), findsOneWidget);
    expect(store.text, 'Buy bread\n');

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Buy bread'), findsOneWidget);
  });

  testWidgets('reads tasks again when resumed', (tester) async {
    final store = await open(tester, '<<<<<<< HEAD\n');
    // The first time after an error, the second one after a change.
    for (final task in ['Buy milk', 'Buy bread']) {
      store.text = '$task\n';
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(task), findsOneWidget);
    }
  });

  testWidgets('ignores a double tap on a checkbox', (tester) async {
    await open(tester, 'Buy milk\n');
    await tester.tap(find.byType(PawCheckbox));
    await tester.tap(find.byType(PawCheckbox));
    await tester.pumpAndSettle();
    expect(find.text('Task completed'), findsOneWidget);
    expect(tester.widget<PawCheckbox>(find.byType(PawCheckbox)).value, isTrue);
  });

  testWidgets('shows fields in both layouts', (tester) async {
    await open(
      tester,
      '(B) Pay +home +flat @bank t:2020-01-01 due:2099-01-05 time:18:00 '
      'est:1:30 rec:+1m url:x\n',
    );
    // Without sections, dates are only in the task.
    await changeSetting(tester, AppSettings.sorting, TaskSorting.file);
    await changeSetting(
      tester,
      AppSettings.timeFormat,
      TimeFormat.twentyFourHours,
    );
    Finder part(String text) => find.textContaining(text);
    for (final text in ['2099 18:00', '+1m', '1 h 30 min', '@bank']) {
      expect(part(text), findsOneWidget, reason: text);
    }
    expect(find.text('+home'), findsOneWidget);
    expect(part('Jan 1, 2020'), findsOneWidget, reason: 'the start date');
    expect(part('url:x'), findsOneWidget);

    await changeSetting(tester, AppSettings.taskLayout, TaskLayout.detailed);
    double top(String text) => tester.getTopLeft(part(text)).dy;
    final rows = [
      for (final text in [
        'Pay',
        'home, flat',
        'bank',
        'Jan 1, 2020',
        'Jan 5, 2099',
        '1 h 30 min',
        '+1m',
      ])
        top(text),
    ];
    expect(rows, orderedEquals([...rows]..sort()));
    expect(top('18:00'), top('Jan 5, 2099'));
  });

  testWidgets('limits a long text', (tester) async {
    final text = 'Long ' * 100;
    await open(tester, '$text\n');
    final finder = find.textContaining('Long Long');
    double height() => tester.getSize(finder).height;
    final three = height();
    await changeSetting(tester, AppSettings.textLines, TextLines.one);
    expect(height(), three / 3);
    await changeSetting(tester, AppSettings.textLines, TextLines.all);
    expect(height(), greaterThan(three));
  });

  testWidgets('shows Markdown and does not change the file', (tester) async {
    const text = 'Read **the [guide](https://dart.dev/guides)** `a_b`\n';
    final store = await open(tester, text);
    final finder = find.text('Read the guide a_b', findRichText: true);
    expect(finder, findsOneWidget);
    expect(find.bySemanticsLabel('Read the guide a_b'), findsOneWidget);
    await tester.longPress(finder);
    await tester.pumpAndSettle();
    expect(finder, findsWidgets);
    expect(store.text, text);
  });

  testWidgets('buttons of the panel change the text', (tester) async {
    final store = await open(tester, 'Old +home @shop\n');
    String text() => tester.widget<TextField>(panel).controller!.text;
    final today = TaskDate(DateTime.now());
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();

    await tester.enterText(panel, 'Buy due:tomorrow ');
    await tester.pumpAndSettle();
    expect(text(), 'Buy due:${today.addDays(1)} ');

    await tap(tester, find.byTooltip('Due date'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Today'));
    await tap(tester, find.text('OK'));
    await tap(tester, find.byTooltip('Priority'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'A'));
    await tap(tester, find.byTooltip('Repeat'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Every week'));
    await tap(tester, find.text('From the due date'));
    await tap(tester, find.byTooltip('Estimate'));
    await tap(tester, find.widgetWithText(ChoiceChip, '30 min'));
    expect(text(), '(A) Buy due:$today time:09:00 rec:+1w est:0:30');

    await tap(tester, find.byTooltip('Project'));
    expect(text(), endsWith(' +'));
    await tap(tester, find.widgetWithText(ActionChip, '+home'));
    expect(text(), endsWith(' +home '));

    await tap(tester, find.text('Add'));
    expect(
      store.text,
      'Old +home @shop\n(A) Buy due:$today time:09:00 rec:+1w est:0:30 +home\n',
    );
  });

  testWidgets('explains a wrong date', (tester) async {
    final store = await open(tester);
    await add(tester, 'Buy due:never');
    expect(find.textContaining('"never" is not a date'), findsOneWidget);
    expect(find.text('Buy due:never'), findsOneWidget);
    expect(store.text, isNull);
  });

  testWidgets('reads time in the 12-hour format', (tester) async {
    final store = await open(tester);
    await add(tester, 'Buy time:25:00');
    expect(find.textContaining('"25:00" is not a time'), findsOneWidget);
    expect(store.text, isNull);
    await tester.enterText(panel, 'Buy time:6pm');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Add'));
    expect(store.text, 'Buy time:18:00\n');
  });

  testWidgets('adds a task with the form', (tester) async {
    final store = await open(tester, 'Old +home\n');
    await changeSetting(
      tester,
      AppSettings.addTasksWith,
      AddTasksWith.taskForm,
    );
    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Write what to do'), findsOneWidget);

    await tester.enterText(form, 'Buy food');
    await tap(tester, find.widgetWithText(FilterChip, 'home'));
    await tap(tester, find.widgetWithText(ActionChip, 'New').last);
    await tester.enterText(find.byType(TextField).last, 'pet shop');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(ChoiceChip, '1 h'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.text, 'Old +home\nBuy food +home @pet-shop est:1:00\n');
  });

  testWidgets('the header is one low line with any font', (tester) async {
    await open(tester, 'Buy milk\nRead\n');
    final header = find.text('0 of 2 done');
    expect(tester.getSize(header).height, lessThanOrEqualTo(32));
    final before = tester.getTopLeft(find.byTooltip('Filter')).dy;
    expect(before, lessThan(60));

    await changeSetting(tester, AppSettings.textSize, TextSize.large);
    await tester.pumpAndSettle();
    expect(tester.getSize(header).height, lessThanOrEqualTo(32));
    expect(tester.getTopLeft(find.byTooltip('Filter')).dy, before);
  });

  testWidgets('the filter is below the buttons and takes the whole width', (
    tester,
  ) async {
    await open(tester, 'Buy milk\n');
    final field = tester.getRect(find.byKey(const ValueKey('filter')));
    expect((field.left, field.right), (16, 404));
    for (final tooltip in ['Open filters', 'Filter', 'Sort']) {
      final button = tester.getRect(find.byTooltip(tooltip));
      expect(button.bottom, lessThanOrEqualTo(field.top), reason: tooltip);
    }
  });

  testWidgets('a completed task moves after a moment', (tester) async {
    final store = await open(tester, 'Buy milk\nRead\n');
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final before = top('Buy milk');

    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(store.text, startsWith('x '), reason: 'it is saved at once');
    expect(top('Buy milk'), before);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsNothing);
    await openDone(tester);
    expect(top('Buy milk'), greaterThan(top('Read')));

    await changeSetting(
      tester,
      AppSettings.completionEffect,
      CompletionEffectKind.none,
    );
    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pump();
    await tester.pump();
    expect(find.text('Read'), findsOneWidget);
    expect(find.textContaining('Done · 2'), findsOneWidget);
  });

  testWidgets('celebrates', (tester) async {
    await open(tester, 'Buy milk\n');
    await changeSetting(
      tester,
      AppSettings.completionEffect,
      CompletionEffectKind.celebration,
    );
    await tester.tap(find.byType(PawCheckbox));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Cat), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(find.byType(Cat), findsOneWidget);
  });

  testWidgets('swipes complete a task and edit its text', (tester) async {
    final store = await open(tester, 'Buy milk +home\n');
    await tester.drag(find.text('Buy milk'), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(store.text, startsWith('x '));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy milk +home\n');

    await tester.drag(find.text('Buy milk'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(panel).controller!.text, 'Buy milk +home');
    await tester.enterText(panel, 'Buy bread');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy bread\n');
    expect(find.text('Task changed'), findsOneWidget);
  });

  testWidgets('a right click opens a menu', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    await tester.tap(find.text('Buy milk'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(ChoiceChip, 'A'));
    expect(store.text, '(A) Buy milk\n');

    await tester.tap(find.text('Buy milk'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Delete'));
    expect(store.text, isEmpty);
  });

  testWidgets('priorities from A to D have colors', (tester) async {
    final store = await open(tester, 'Buy milk\n(E) Read\n');
    await tester.tap(find.text('Buy milk'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    Color? flag(String letter) => tester
        .widget<Icon>(
          find.descendant(
            of: find.widgetWithText(ChoiceChip, letter),
            matching: find.byIcon(Icons.flag),
          ),
        )
        .color;
    final colors = PriorityColors.of(tester.element(find.text('Read')));
    expect(
      {for (final letter in 'ABCD'.split('')) flag(letter), colors.other},
      hasLength(5),
      reason: 'all are different',
    );
    await tap(tester, find.widgetWithText(ChoiceChip, 'D'));
    expect(store.text, '(D) Buy milk\n(E) Read\n');
  });

  testWidgets('any priority can be chosen', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    Future<void> openForm() async {
      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
    }

    Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
    Finder inDialog(Finder finder) =>
        find.descendant(of: find.byType(AlertDialog), matching: finder);
    // An estimate has the same button below.
    Future<void> openOther() => tap(tester, chip('Other').first);

    await openForm();
    await openOther();
    expect(inDialog(find.byType(ChoiceChip)), findsNWidgets(22));
    expect(inDialog(chip('D')), findsNothing);
    await tap(tester, inDialog(find.text('Cancel')));
    await openOther();
    await tap(tester, inDialog(chip('Z')));
    await tap(tester, find.text('Save'));
    expect(store.text, '(Z) Buy milk\n');

    await openForm();
    expect(tester.widget<ChoiceChip>(chip('Z')).selected, isTrue);
    await tap(tester, chip('Z'));
    await tap(tester, inDialog(chip('F')));
    expect(chip('Z'), findsNothing);
    await tap(tester, chip('None').first);
    await tap(tester, find.text('Save'));
    expect(store.text, 'Buy milk\n');

    // The menu saves a choice at once.
    await tester.tap(find.text('Buy milk'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await openOther();
    await tap(tester, inDialog(chip('E')));
    expect(store.text, '(E) Buy milk\n');
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('gestures are changed in the settings', (tester) async {
    final store = await open(tester, 'Buy milk\nRead\n');
    await changeSetting(tester, AppSettings.swipeRight, TaskGesture.delete);
    await changeSetting(tester, AppSettings.swipeLeft, TaskGesture.nothing);
    await tester.drag(find.text('Buy milk'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    await tester.drag(find.text('Buy milk'), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(store.text, 'Read\n');
  });

  testWidgets('swipes do not start at the edge', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    tester.view.systemGestureInsets = const FakeViewPadding(
      left: 30,
      right: 30,
    );
    await tester.pumpAndSettle();
    final y = tester.getCenter(find.text('Buy milk')).dy;
    await tester.dragFrom(Offset(20, y), const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy milk\n');
    await tester.dragFrom(Offset(60, y), const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(store.text, startsWith('x '));
  });

  testWidgets('deleting asks if messages are turned off', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    await changeSetting(tester, AppSettings.undoMessages, false);
    await tester.tap(find.text('Buy milk'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Delete'));
    expect(find.text('Delete this task?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(store.text, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('does not undo if the task was changed', (tester) async {
    final store = await open(tester, 'Buy milk\n');
    await tester.tap(find.byType(PawCheckbox));
    await tester.pumpAndSettle();
    store.text = 'Buy bread\n';
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy bread\n');
    expect(find.textContaining('changed or removed'), findsOneWidget);
  });

  testWidgets('changes the order and remembers it', (tester) async {
    await open(tester, 'Buy +shop\n(A) Read +home t:2099-01-01\nCall\n');
    expect(find.text('Read'), findsNothing);
    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show future tasks'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Project'));
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final rows = [
      for (final text in ['home · 1', 'shop · 1', 'No project · 1']) top(text),
    ];
    expect(rows, orderedEquals([...rows]..sort()));
    expect(
      containerOf(tester).read(settingsProvider).of(AppSettings.sorting),
      TaskSorting.project,
    );
  });

  testWidgets('moves overdue tasks to today', (tester) async {
    const lines = 'Late due:2020-01-01 time:9:00\nOld due:2020-01-02\nNew\n';
    final store = await open(tester, lines);
    await tester.tap(find.text('Move to today'));
    await tester.pumpAndSettle();
    final today = TaskDate(DateTime.now());
    expect(store.text, 'Late due:$today time:9:00\nOld due:$today\nNew\n');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.text, lines);

    await changeSetting(tester, AppSettings.overdueTasks, OverdueTasks.section);
    expect(find.text('Move to today'), findsNothing);
    expect(find.text('Overdue · 2'), findsOneWidget);
    await changeSetting(tester, AppSettings.overdueTasks, OverdueTasks.byDate);
    expect(find.text('Overdue · 2'), findsNothing);
  });

  testWidgets('archives and returns tasks', (tester) async {
    const lines = 'Buy\nx 2026-01-02 Read\nx 2026-01-01 Call\n';
    final archive = MemoryTaskStore('x 2025-01-01 Old\nx 2025-01-02 New\n');
    final store = await openApp(tester, tasks: lines, archive: archive);
    expect(find.text('Read'), findsNothing);
    await openDone(tester);
    expect(find.text('Read'), findsOneWidget);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(store.text, 'Buy\n');
    expect(find.text('2 tasks archived'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.text, lines);
    expect(archive.text, 'x 2025-01-01 Old\nx 2025-01-02 New\n');

    await tester.tap(find.byTooltip('Open filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Archive'));
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('New'), lessThan(top('Old')));
    await tester.tap(find.byTooltip('Return to the list').first);
    await tester.pumpAndSettle();
    expect(find.text('New'), findsNothing);
    expect(store.text, '${lines}x 2025-01-02 New\n');
  });

  testWidgets('hides completed tasks in the archive', (tester) async {
    await open(tester, 'x Read\n');
    await changeSetting(tester, AppSettings.doneTasks, DoneTasks.archiveView);
    expect(find.textContaining('Done · '), findsNothing);
    expect(find.textContaining('All done'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Open filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Done · 1'), findsOneWidget);
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
  });

  testWidgets('says that other tasks start later', (tester) async {
    await open(tester, 'Read t:2099-01-01\n');
    expect(find.text('Nothing to do now'), findsOneWidget);
  });

  testWidgets('creates only visible sections', (tester) async {
    final today = TaskDate(DateTime.now());
    await open(
      tester,
      [for (var i = 0; i < 300; i++) 'Task $i due:${today.addDays(i)}\n']
          .join(),
    );
    int headers() =>
        find.byType(SectionHeader, skipOffstage: false).evaluate().length;
    expect(headers(), inInclusiveRange(5, 20));

    await tester.tap(find.byType(PawCheckbox).first);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Task 0'), findsNothing);
    expect(find.text('Task 1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Task 299'),
      5000,
      scrollable: find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first,
      maxScrolls: 100,
    );
    expect(headers(), inInclusiveRange(5, 20));
  });
}
