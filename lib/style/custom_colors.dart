import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/style/color_dialog.dart';
import 'package:tasukami/style/custom_style.dart';
import 'package:tasukami/style/style_preview.dart';
import 'package:tasukami/style/style_provider.dart';

/// Chooses three colors of each theme. They are used after they are saved.
class CustomColors extends ConsumerStatefulWidget {
  const CustomColors({super.key});

  @override
  ConsumerState<CustomColors> createState() => _CustomColorsState();
}

class _CustomColorsState extends ConsumerState<CustomColors> {
  late CustomStyle _style = CustomStyle.parse(
    ref.read(settingsProvider).of(AppSettings.customColors),
  );

  Future<void> _save() async {
    final settings = ref.read(settingsProvider.notifier);
    await settings.set(AppSettings.customColors, _style.source);
    await settings.set(AppSettings.styleKind, StyleKind.colors);
  }

  Future<void> _reset() async {
    final settings = ref.read(settingsProvider.notifier);
    setState(() => _style = const CustomStyle());
    await settings.set(AppSettings.customColors, '');
    await settings.set(AppSettings.styleKind, StyleKind.catppuccin);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final isSaved =
        ref.setting(AppSettings.styleKind) == StyleKind.colors &&
        ref.setting(AppSettings.customColors) == _style.source;
    final themes = themesOf(ref.watch(palettesProvider), _style);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        for (final (name, theme) in [
          (texts.lightTheme, themes.light),
          (texts.darkTheme, themes.dark),
        ])
          _buildTheme(name, theme),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 8,
          children: [
            TextButton(onPressed: _reset, child: Text(texts.reset)),
            FilledButton(
              onPressed: isSaved ? null : _save,
              child: Text(texts.save),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTheme(String name, ThemeData theme) {
    final texts = Texts.of(context);
    final brightness = theme.brightness;
    final scheme = theme.colorScheme;
    final isReadable = [scheme.surface, scheme.surfaceContainer].every(
      (e) => AppTheme.contrast(scheme.onSurface, e) >= AppTheme.minContrast,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            for (final (color, label, current) in [
              (StyleColor.background, texts.backgroundColor, scheme.surface),
              (StyleColor.text, texts.textColor, scheme.onSurface),
              (StyleColor.accent, texts.accent, scheme.primary),
            ])
              _ColorRow(
                label: label,
                color: _style[brightness][color] ?? current,
                onChanged: (value) => setState(
                  () => _style = _style.withColor(brightness, color, value),
                ),
              ),
            StylePreview(theme),
            if (!isReadable)
              Row(
                spacing: 8,
                children: [
                  Icon(
                    Icons.warning_amber,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  Expanded(child: Text(texts.hardToRead)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ColorRow extends StatelessWidget {
  final String label;
  final Color color;
  final void Function(Color color) onChanged;

  const _ColorRow({
    required this.label,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(formatColor(color)),
    trailing: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
    ),
    onTap: () async {
      final chosen = await ColorDialog.show(context, label, color);
      if (chosen != null) onChanged(chosen);
    },
  );
}
