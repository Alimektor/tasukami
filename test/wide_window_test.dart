import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/side_menu.dart';

import 'support.dart';

void main() {
  testWidgets('has both menus at the side of a wide window', (tester) async {
    await openApp(tester, tasks: 'Buy @shop\nRead +home\n');
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.enterText(find.byType(TextField), '@shop');
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byTooltip('Open filters'), findsNothing);
    expect(find.text('Read'), findsNothing, reason: 'the filter is kept');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '@shop',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(SideMenu),
        matching: find.widgetWithText(ListTile, 'home'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks'), findsOneWidget, reason: 'both work');
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Buy'), findsNothing);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(SideMenu), findsNothing);
    await tester.tap(find.byIcon(Icons.check_circle_outline).first);
    await tester.pumpAndSettle();

    await changeSetting(tester, AppSettings.adaptToWidth, false);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byTooltip('Open filters'), findsOneWidget);
  });
}
