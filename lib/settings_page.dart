import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/settings/settings_menu.dart';
import 'package:tasukami/settings/settings_menu_page.dart';
import 'package:tasukami/settings_provider.dart';

/// The tab with menus of settings and search.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.settings)),
      body: PageBody(
        child: ListenableBuilder(
          listenable: _query,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                key: const ValueKey('settings search'),
                controller: _query,
                decoration: InputDecoration(
                  isDense: true,
                  border: searchBorder,
                  prefixIcon: const Icon(Icons.search),
                  hintText: texts.searchSettings,
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: texts.clear,
                          onPressed: _query.clear,
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              _query.text.trim().isEmpty ? _buildMenus() : _buildFound(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenus() {
    final texts = Texts.of(context);
    return Card(
      child: Column(
        children: [
          for (final menu in SettingsMenu.all)
            ListTile(
              leading: Icon(menu.icon),
              title: Text(menu.title(texts)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => SettingsMenuPage.open(context, menu),
            ),
        ],
      ),
    );
  }

  Widget _buildFound() {
    final texts = Texts.of(context);
    final settings = ref.watch(settingsProvider);
    final found = findSettings(_query.text, texts);
    if (found.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(texts.nothingFound),
      );
    }
    return Card(
      child: Column(
        children: [
          for (final (:menu, :setting, :title) in found)
            ListTile(
              leading: Icon(menu.icon),
              title: Text(title),
              subtitle: setting == null
                  ? null
                  : Text(switch (settings.of(setting)) {
                      final TimeOfDay time => time.format(context),
                      final value => setting.labelOf(value, texts),
                    }),
              onTap: () =>
                  SettingsMenuPage.open(context, menu, highlighted: setting),
            ),
        ],
      ),
    );
  }
}
