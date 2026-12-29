import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings_provider.dart';

/// Chooses a palette of the dark theme and the accent of both themes.
class CatppuccinChoices extends ConsumerWidget {
  const CatppuccinChoices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    final dark = ref.setting(AppSettings.darkPalette);
    final palette = theme.brightness == Brightness.dark
        ? dark.palette
        : Palette.latte;

    Widget chips<T extends Enum>(
      ChoiceSetting<T> setting,
      Color Function(T value) colorOf,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(setting.title(texts), style: theme.textTheme.titleSmall),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in setting.labels.keys)
              ChoiceChip(
                showCheckmark: false,
                avatar: CircleAvatar(backgroundColor: colorOf(value)),
                label: Text(setting.labelOf(value, texts)),
                selected: ref.setting(setting) == value,
                onSelected: (_) =>
                    ref.read(settingsProvider.notifier).set(setting, value),
              ),
          ],
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        chips(AppSettings.darkPalette, (value) => value.palette.base),
        chips(AppSettings.accent, (value) => value.of(palette)),
      ],
    );
  }
}
