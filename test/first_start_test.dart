import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/examples.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  testWidgets('adds examples and removes unchanged ones', (tester) async {
    final store = await openApp(tester, isFirstStart: true);
    final entries = containerOf(tester).read(taskListProvider).value!;
    expect(entries.examples, hasLength(4));
    expect(find.text('Connect with Git'), findsOneWidget);

    store.text = store.text!.replaceFirst('+tasukami', '+cats');
    await containerOf(tester).read(taskListProvider.notifier).refresh();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove examples'));
    await tester.pumpAndSettle();
    expect(store.text, allOf(contains('+cats'), hasLength(lessThan(60))));
    expect(find.text('Remove examples'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Remove examples'), findsOneWidget);
  });

  testWidgets('adds nothing to an existing empty file', (tester) async {
    final store = await openApp(tester, tasks: '', isFirstStart: true);
    expect(store.text, isEmpty);
    expect(find.text('No tasks'), findsOneWidget);
  });

  testWidgets('clears a filter without results', (tester) async {
    await openApp(tester, tasks: 'Read\n');
    final field = find.byKey(const ValueKey('filter'));
    await tester.enterText(field, 'milk');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Clear filter'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('says that today is done', (tester) async {
    final today = TaskDate(DateTime.now());
    await openApp(tester, tasks: 'Now due:$today\nLater\n');
    CatMood mood() => tester.widget<Cat>(find.byType(Cat)).mood;
    expect(mood(), CatMood.awake);
    await tester.drag(find.text('Now'), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('All done for today'), findsOneWidget);
    expect(find.text('1 task left'), findsOneWidget);
    expect(mood(), CatMood.happy);
  });
}
