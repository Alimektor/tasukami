import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/paw_checkbox.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/task_text.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  Future<MemoryTaskStore> open(WidgetTester tester, [String? text]) =>
      openApp(tester, tasks: text);

  Future<void> add(WidgetTester tester, String line) async {
    await tester.enterText(find.byKey(const ValueKey('new task')), line);
    await tester.tap(find.byTooltip('Add'));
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
    expect(find.text('Call mom'), findsOneWidget);
    for (final detail in ['A', '+family', '@phone']) {
      expect(find.text(detail), findsOneWidget);
    }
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
    await tester.enterText(
      find.byKey(const ValueKey('edit text')),
      'Buy bread @shop',
    );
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
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tomorrow'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'B'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final tomorrow = TaskDate(DateTime.now()).addDays(1);
    expect(store.text, '(B) Buy milk est:5m due:$tomorrow\n');
    expect(find.textContaining('Upcoming'), findsOneWidget);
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
    expect(store.text, 'Read\nBuy milk\n');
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

    await tester.enterText(
      find.byKey(const ValueKey('edit text')),
      '<<<<<<< x',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid task'), findsOneWidget);

    store.text = 'Buy bread\n';
    await tester.enterText(
      find.byKey(const ValueKey('edit text')),
      'Buy milk @shop',
    );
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
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.widget<PawCheckbox>(find.byType(PawCheckbox)).value, isTrue);
  });

  testWidgets('shows fields in both layouts', (tester) async {
    await open(
      tester,
      '(B) Pay +home +flat @bank t:2099-01-01 due:2099-01-05 time:18:00 '
      'est:1:30 rec:+1m url:x\n',
    );
    Finder part(String text) => find.textContaining(text);
    for (final text in ['2099 18:00', '+1m', '1 h 30 min', '@bank']) {
      expect(part(text), findsOneWidget, reason: text);
    }
    expect(find.text('+home'), findsOneWidget);
    expect(part('Jan 1, 2099'), findsOneWidget, reason: 'the start date');
    expect(part('url:x'), findsOneWidget);

    await changeSetting(tester, AppSettings.taskLayout, TaskLayout.detailed);
    double top(String text) => tester.getTopLeft(part(text)).dy;
    final rows = [
      for (final text in [
        'Pay',
        'home, flat',
        'bank',
        'Jan 1, 2099',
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

  test('splits links', () {
    expect(splitLinks('Read https://dart.dev/guides?a=b now'), [
      (text: 'Read ', link: null),
      (text: 'dart.dev', link: Uri.parse('https://dart.dev/guides?a=b')),
      (text: ' now', link: null),
    ]);
    for (final text in ['No links', 'http://', 'a:b', '']) {
      expect(splitLinks(text).map((part) => part.link), everyElement(isNull));
    }
  });
}
