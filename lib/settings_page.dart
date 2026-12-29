import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/files_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_settings.dart';
import 'package:tasukami/task_store_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(Texts.of(context).settings)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SettingsSection(
                  title: Texts.of(context).theme,
                  child: SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(Texts.of(context).themeSystem),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Latte'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Mocha'),
                      ),
                    ],
                    selected: {ref.watch(settingsProvider).themeMode},
                    onSelectionChanged: (modes) => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(modes.single),
                  ),
                ),
                // On a phone, files are in the private directory.
                if (isDesktop)
                  SettingsSection(
                    title: Texts.of(context).files,
                    child: const FilesSettings(),
                  ),
                SettingsSection(
                  title: Texts.of(context).synchronization,
                  child: const SyncSettings(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A card with a title.
class SettingsSection extends StatelessWidget {
  final String title;
  final Widget child;

  const SettingsSection({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
