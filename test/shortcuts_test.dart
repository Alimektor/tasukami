import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_task.dart';
import 'package:tasukami/filter_page.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  const lines = 'A\nB\nC\n';
  final today = TaskDate(DateTime.now());

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    LogicalKeyboardKey? withKey,
  }) async {
    if (withKey != null) await tester.sendKeyDownEvent(withKey);
    await tester.sendKeyEvent(key);
    if (withKey != null) await tester.sendKeyUpEvent(withKey);
    await tester.pumpAndSettle();
  }

  const control = LogicalKeyboardKey.controlLeft;

  String? chosen(WidgetTester tester) =>
      containerOf(tester).read(chosenTaskProvider)?.line;

  testWidgets('changes the chosen task', (tester) async {
    final store = await openApp(tester, tasks: lines);
    await press(tester, LogicalKeyboardKey.space);
    expect(store.text, lines, reason: 'nothing is chosen');
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(chosen(tester), 'B');
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(chosen(tester), 'A');

    await press(tester, LogicalKeyboardKey.space);
    expect(store.text, startsWith('x $today A\n'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(chosen(tester), 'B', reason: 'it is in the same place');
    await press(tester, LogicalKeyboardKey.delete);
    expect(store.text, 'x $today A\nC\n');
    await press(tester, LogicalKeyboardKey.keyZ, withKey: control);
    await press(tester, LogicalKeyboardKey.keyZ, withKey: control);
    expect(store.text, lines);

    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text('Edit task'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.text('Edit task'), findsNothing);
    await press(tester, LogicalKeyboardKey.escape);
    expect(chosen(tester), isNull);
  });

  testWidgets('does not disturb typing', (tester) async {
    final store = await openApp(tester, tasks: lines);
    await press(tester, LogicalKeyboardKey.slash);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isTrue);
    await press(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(TextField), findsOneWidget, reason: 'no new task');
    await press(tester, LogicalKeyboardKey.keyA, withKey: control);
    expect(containerOf(tester).read(selectionProvider), isNull);
    await press(tester, LogicalKeyboardKey.escape);
    expect(field.focusNode!.hasFocus, isFalse);
    await press(tester, LogicalKeyboardKey.keyN);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(store.text, lines);
  });

  testWidgets('does not return to the search field by itself', (tester) async {
    await openApp(tester, tasks: lines);
    bool isSearching() => tester
        .widget<TextField>(find.byKey(const ValueKey('filter')))
        .focusNode!
        .hasFocus;
    expect(isSearching(), isFalse, reason: 'the application is just open');
    await tester.tap(find.byKey(const ValueKey('filter')));
    await tester.pumpAndSettle();
    expect(isSearching(), isTrue);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TextField), findsOneWidget);
    expect(isSearching(), isFalse);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(chosen(tester), 'A', reason: 'keys still work');
  }, variant: TargetPlatformVariant.all());

  testWidgets('opens pages and selects tasks', (tester) async {
    await openApp(tester, tasks: lines);
    await press(tester, LogicalKeyboardKey.keyA, withKey: control);
    Set<TaskEntry>? selected() =>
        containerOf(tester).read(selectionProvider)?.entries;
    expect(selected(), hasLength(3));
    await press(tester, LogicalKeyboardKey.keyA, withKey: control);
    expect(selected(), isEmpty);
    await press(tester, LogicalKeyboardKey.escape);
    expect(selected(), isNull);

    await press(tester, LogicalKeyboardKey.keyF);
    expect(find.byType(FilterPage), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(FilterPage), findsNothing);

    HomeTab tab() => containerOf(tester).read(homeTabProvider);
    await press(tester, LogicalKeyboardKey.comma, withKey: control);
    expect(tab(), HomeTab.settings);
    await press(tester, LogicalKeyboardKey.digit1, withKey: control);
    expect(tab(), HomeTab.tasks);
    await press(tester, LogicalKeyboardKey.comma, withKey: control);
    await press(tester, LogicalKeyboardKey.keyF, withKey: control);
    expect(tab(), HomeTab.tasks);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
  });

  testWidgets(
    'shows keys in tooltips and scrolls to the chosen task',
    (tester) async {
      await openApp(
        tester,
        tasks: [for (var i = 0; i < 40; i++) 'T$i\n'].join(),
      );
      final isApple = defaultTargetPlatform == TargetPlatform.macOS;
      expect(
        find.byTooltip(isApple ? 'New task (⌘N)' : 'New task (Ctrl+N)'),
        findsOneWidget,
      );
      for (var i = 0; i < 30; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
      }
      expect(chosen(tester), 'T29');
      expect(find.text('T29').hitTestable(), findsOneWidget);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }),
  );
}
