import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/main.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  final filterField = find.byKey(const ValueKey('filter'));
  late MemoryTaskStore config;

  Future<void> open(WidgetTester tester, {String? saved}) async {
    config = MemoryTaskStore(saved);
    final tasks = MemoryTaskStore(
      'Buy milk @shop\nRead @home\nx Buy eggs @shop\n',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskStoreProvider.overrideWith((ref) => tasks),
          configStoreProvider.overrideWith((ref) => config),
        ],
        child: const TasukamiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectTasks(List<String> expected) {
    for (final task in ['Buy milk', 'Read', 'Buy eggs']) {
      expect(
        find.text(task),
        expected.contains(task) ? findsOneWidget : findsNothing,
        reason: task,
      );
    }
  }

  Future<void> type(WidgetTester tester, String query) async {
    await tester.enterText(filterField, query);
    await tester.pumpAndSettle();
  }

  testWidgets('filters tasks while typing', (tester) async {
    await open(tester);
    expectTasks(['Buy milk', 'Read', 'Buy eggs']);
    await type(tester, 'buy');
    expectTasks(['Buy milk']);
    await type(tester, 'buy & done');
    expectTasks(['Buy eggs']);

    // The previous filter is used until the new one is complete.
    await type(tester, 'buy & done |');
    expectTasks(['Buy eggs']);
    expect(find.text('Expected a condition'), findsOneWidget);
    await type(tester, 'buy & done | @home');
    expectTasks(['Buy eggs', 'Read']);

    await type(tester, '@nowhere');
    expect(find.text('No matching tasks'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear filter'));
    await tester.pumpAndSettle();
    expectTasks(['Buy milk', 'Read', 'Buy eggs']);
  });

  testWidgets('saves a filter', (tester) async {
    await open(tester);
    await type(tester, '@shop');
    await tester.tap(find.byTooltip('Save filter'));
    await tester.pumpAndSettle();

    final name = find.byType(TextFormField);
    await tester.enterText(name, ' ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('must be one non-empty line'), findsOneWidget);
    expect(config.text, isNull);

    await tester.enterText(name, 'Shop');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(config.text, "[filters]\nShop = '@shop'\n");
    expect(find.widgetWithText(InputChip, 'Shop'), findsOneWidget);
  });

  testWidgets('uses, deletes and restores a saved filter', (tester) async {
    await open(tester, saved: "[filters]\nShop = '@shop'\n");
    final chip = find.widgetWithText(InputChip, 'Shop');

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expectTasks(['Buy milk']);
    expect(tester.widget<InputChip>(chip).selected, isTrue);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expectTasks(['Buy milk', 'Read', 'Buy eggs']);

    await tester.tap(find.byTooltip('Delete filter'));
    await tester.pumpAndSettle();
    expect(chip, findsNothing);
    expect(config.text, '[filters]\n');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(chip, findsOneWidget);
    expect(config.text, "[filters]\nShop = '@shop'\n");
  });

  testWidgets('reads filters again', (tester) async {
    await open(tester);
    config.text = "[filters]\nHome = '@home'\n";
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Home'), findsOneWidget);
  });
}
