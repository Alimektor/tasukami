import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  testWidgets('Check if app starts', (tester) async {
    await openApp(tester);
  });
}
