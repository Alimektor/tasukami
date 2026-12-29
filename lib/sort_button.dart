import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/filter_page.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings_provider.dart';

/// Changes the order of tasks and how they are shown.
class SortButton extends ConsumerWidget {
  const SortButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final sorting = ref.watch(sortingProvider);
    final settings = ref.read(settingsProvider.notifier);

    MenuItemButton item(String text, bool isChecked, VoidCallback onPressed) =>
        MenuItemButton(
          leadingIcon: Icon(isChecked ? Icons.check : null),
          onPressed: onPressed,
          child: Text(text),
        );
    MenuItemButton toggle<T>(Setting<T> setting, String text, T on, T off) {
      final isOn = ref.setting(setting) == on;
      return item(text, isOn, () => settings.set(setting, isOn ? off : on));
    }

    return MenuAnchor(
      menuChildren: [
        for (final MapEntry(key: value, value: label)
            in AppSettings.sorting.labels.entries)
          item(
            label(texts),
            value == sorting,
            () => ref.read(filterProvider.notifier).setSorting(value),
          ),
        const Divider(),
        toggle(
          AppSettings.taskLayout,
          texts.detailedLayout,
          TaskLayout.detailed,
          TaskLayout.compact,
        ),
        toggle(
          AppSettings.doneTasks,
          texts.showDoneTasks,
          DoneTasks.section,
          DoneTasks.archiveView,
        ),
        toggle(
          AppSettings.futureTasks,
          texts.showFutureTasks,
          FutureTasks.pale,
          FutureTasks.hidden,
        ),
      ],
      // The tooltip is not opened by a long tap, because it opens the filter.
      builder: (context, menu, _) => TooltipTheme(
        data: const TooltipThemeData(triggerMode: TooltipTriggerMode.manual),
        child: IconButton(
          tooltip: texts.sort,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          onLongPress: () => FilterPage.open(context),
          icon: const Icon(Icons.sort),
        ),
      ),
    );
  }
}
