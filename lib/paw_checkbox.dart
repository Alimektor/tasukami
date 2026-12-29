import 'package:material_ui/material_ui.dart';

/// A checkbox that shows a paw print when it is checked.
class PawCheckbox extends StatelessWidget {
  final bool value;
  final VoidCallback onChanged;

  /// The outline of an unchecked box.
  final Color color;
  final String label;

  const PawCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isStill = MediaQuery.disableAnimationsOf(context);
    final duration = isStill
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Semantics(
      checked: value,
      label: label,
      child: InkResponse(
        onTap: onChanged,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? scheme.primary : Colors.transparent,
                border: Border.all(
                  color: value ? scheme.primary : color,
                  width: 2,
                ),
              ),
              child: AnimatedScale(
                scale: value ? 1 : 0,
                duration: duration,
                curve: Curves.easeOutBack,
                child: Icon(Icons.pets, size: 16, color: scheme.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
