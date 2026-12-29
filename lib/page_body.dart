import 'package:material_ui/material_ui.dart';

/// Content of a page that is not too wide to read.
class PageBody extends StatelessWidget {
  final Widget child;

  const PageBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: child,
      ),
    ),
  );
}
