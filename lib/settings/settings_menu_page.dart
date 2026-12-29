import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings/setting_tile.dart';
import 'package:tasukami/settings/settings_menu.dart';
import 'package:tasukami/settings_provider.dart';

/// Shows one [menu] with all its settings.
class SettingsMenuPage extends ConsumerWidget {
  final SettingsMenu menu;

  /// The setting found with search, or `null`.
  final Setting<Object?>? highlighted;

  const SettingsMenuPage(this.menu, {super.key, this.highlighted});

  static Future<void> open(
    BuildContext context,
    SettingsMenu menu, {
    Setting<Object?>? highlighted,
  }) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => SettingsMenuPage(menu, highlighted: highlighted),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final settings = ref.watch(settingsProvider);
    final changed = menu.advanced.where(settings.isChanged).length;
    return Scaffold(
      appBar: AppBar(title: Text(menu.title(texts))),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (menu.content case final content?)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: content,
                ),
              ),
            if (menu.content != null && menu.settings.isNotEmpty)
              const SizedBox(height: 16),
            if (menu.settings.isNotEmpty)
              Card(
                child: Column(
                  children: [
                    for (final setting in menu.settings) _buildSetting(setting),
                  ],
                ),
              ),
            if (menu.advanced.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: ExpansionTile(
                  shape: const Border(),
                  initiallyExpanded: menu.advanced.contains(highlighted),
                  title: Text(
                    changed == 0
                        ? texts.advanced
                        : texts.advancedChanged(changed),
                  ),
                  children: [
                    for (final setting in menu.advanced) _buildSetting(setting),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSetting(Setting<Object?> setting) => setting == highlighted
      ? _Highlight(child: SettingTile(setting))
      : SettingTile(setting);
}

/// Scrolls to [child] and marks it.
class _Highlight extends StatefulWidget {
  final Widget child;

  const _Highlight({required this.child});

  @override
  State<_Highlight> createState() => _HighlightState();
}

class _HighlightState extends State<_Highlight> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: widget.child,
  );
}
