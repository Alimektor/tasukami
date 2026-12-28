import 'package:flutter_test/flutter_test.dart';

import 'package:tasukami/main.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  testWidgets('Check if app starts', (WidgetTester tester) async {
    await tester.pumpWidget(
      TasukamiApp(openStore: () async => MemoryTaskStore()),
    );
  });
}
