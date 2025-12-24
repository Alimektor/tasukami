import 'package:flutter_test/flutter_test.dart';

import 'package:tasukami/main.dart';

void main() {
  testWidgets('Check if app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
  });
}
