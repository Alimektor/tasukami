import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tasukami/main.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  testWidgets('Check if app starts', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskStoreProvider.overrideWith((ref) => MemoryTaskStore()),
          configStoreProvider.overrideWith((ref) => MemoryTaskStore()),
        ],
        child: const TasukamiApp(),
      ),
    );
  });
}
