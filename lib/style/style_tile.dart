import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/style/style_page.dart';

/// Opens [StylePage] from the settings.
class StyleTile extends StatelessWidget {
  const StyleTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.format_paint_outlined),
    title: Text(Texts.of(context).customStyle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => StylePage.open(context),
  );
}
