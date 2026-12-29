import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/paw_checkbox.dart';

/// Shows one task with colors of [theme].
class StylePreview extends StatelessWidget {
  final ThemeData theme;

  const StylePreview(this.theme, {super.key});

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final scheme = theme.colorScheme;
    return Theme(
      data: theme,
      child: Material(
        color: scheme.surface,
        borderRadius: cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              Card(
                child: ListTile(
                  textColor: scheme.onSurface,
                  leading: ExcludeFocus(
                    child: IgnorePointer(
                      child: PawCheckbox(
                        value: true,
                        onChanged: () {},
                        color: scheme.outline,
                        label: texts.previewTask,
                      ),
                    ),
                  ),
                  title: Text(texts.previewTask),
                  subtitle: Text(
                    texts.today,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  trailing: Icon(Icons.flag, color: scheme.error),
                ),
              ),
              Text(
                texts.previewButton,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
