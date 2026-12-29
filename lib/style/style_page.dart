import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/style/catppuccin_choices.dart';

/// Changes colors of the application.
class StylePage extends StatelessWidget {
  const StylePage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (context) => const StylePage()),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(Texts.of(context).customStyle)),
    body: PageBody(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [CatppuccinChoices()],
      ),
    ),
  );
}
