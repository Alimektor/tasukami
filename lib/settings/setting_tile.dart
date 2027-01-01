import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/duration_dialog.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/settings/line_dialog.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/stats/shared_stats.dart';

/// Shows and changes any [Setting].
class SettingTile extends ConsumerWidget {
  final Setting<Object?> setting;

  const SettingTile(this.setting, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final title = Text(setting.title(texts));
    final help = setting.help?.call(texts);
    switch (setting) {
      case final SwitchSetting setting:
        return SwitchListTile(
          title: title,
          subtitle: help == null ? null : Text(help),
          value: ref.setting(setting),
          onChanged: (value) =>
              ref.read(settingsProvider.notifier).set(setting, value),
        );
      case final ChoiceSetting<Enum> setting:
        final value = ref.setting<Enum>(setting);
        return ListTile(
          title: title,
          subtitle: Text([setting.labelOf(value, texts), ?help].join('\n')),
          onTap: () => _choose(context, ref, setting, value),
        );
      case final DurationSetting setting:
        final value = ref.watch(statsTimeProvider(setting));
        return ListTile(
          title: title,
          subtitle: Text([setting.labelOf(value, texts), ?help].join('\n')),
          onTap: () async {
            final chosen = await DurationDialog.show(
              context,
              title: setting.title(texts),
              value: value,
              max: setting.max,
            );
            if (chosen == null || !context.mounted) return;
            final messenger = ref.read(messengerProvider);
            final error = await setStatsTime(ref, setting, chosen);
            if (error != null) messenger.show(error);
          },
        );
      case final LineSetting setting:
        final value = ref.setting(setting);
        return ListTile(
          title: title,
          subtitle: Text([setting.labelOf(value, texts), ?help].join('\n')),
          onTap: () async {
            final settings = ref.read(settingsProvider.notifier);
            final text = await LineDialog.show(
              context,
              setting: setting,
              value: value,
            );
            if (text != null) await settings.set(setting, text);
          },
        );
      case TextSetting():
        return const SizedBox.shrink();
      case final TimeSetting setting:
        final value = ref.setting(setting);
        return ListTile(
          title: title,
          subtitle: Text(value.format(context)),
          onTap: () async {
            final settings = ref.read(settingsProvider.notifier);
            final chosen = await showTimePicker(
              context: context,
              initialTime: value,
            );
            if (chosen != null) await settings.set(setting, chosen);
          },
        );
    }
  }

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    ChoiceSetting<Enum> setting,
    Enum value,
  ) async {
    final settings = ref.read(settingsProvider.notifier);
    final chosen = await showDialog<Enum>(
      context: context,
      builder: (context) {
        final texts = Texts.of(context);
        return SimpleDialog(
          title: Text(setting.title(texts)),
          children: [
            RadioGroup<Enum>(
              groupValue: value,
              onChanged: (value) => Navigator.pop(context, value),
              child: Column(
                children: [
                  for (final value in setting.labels.keys)
                    RadioListTile<Enum>(
                      value: value,
                      title: Text(setting.labelOf(value, texts)),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
    if (chosen != null) await settings.set<Enum>(setting, chosen);
  }
}
