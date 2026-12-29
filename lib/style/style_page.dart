import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/style/catppuccin_choices.dart';
import 'package:tasukami/style/custom_colors.dart';
import 'package:tasukami/style/style_text.dart';

/// Changes colors of the application.
class StylePage extends ConsumerStatefulWidget {
  const StylePage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (context) => const StylePage()),
  );

  @override
  ConsumerState<StylePage> createState() => _StylePageState();
}

class _StylePageState extends ConsumerState<StylePage> {
  /// Is opened here, but is used only after it is saved.
  late StyleKind _kind = ref.read(settingsProvider).of(AppSettings.styleKind);

  void _open(StyleKind kind) {
    setState(() => _kind = kind);
    if (kind == StyleKind.catppuccin) {
      ref.read(settingsProvider.notifier).set(AppSettings.styleKind, kind);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.customStyle)),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final MapEntry(key: kind, value: label)
                    in AppSettings.styleKind.labels.entries)
                  ChoiceChip(
                    label: Text(label(texts)),
                    selected: kind == _kind,
                    onSelected: (_) => _open(kind),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            switch (_kind) {
              StyleKind.catppuccin => const CatppuccinChoices(),
              StyleKind.colors => const CustomColors(),
              StyleKind.text => const StyleText(),
            },
          ],
        ),
      ),
    );
  }
}
