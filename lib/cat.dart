import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';

/// What the cat tells the user. The meaning is described in DESIGN.md.
enum CatMood { awake, happy, asleep, worried }

/// A head of a cat drawn with colors of the theme.
///
/// It is a decoration, so the same information must also be in a text.
class Cat extends ConsumerWidget {
  final CatMood mood;
  final double size;

  const Cat({super.key, required this.mood, this.size = 72});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.setting(AppSettings.showCat)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: CatPainter(
          mood: mood,
          fur: scheme.primary,
          lines: scheme.onPrimary,
          accent: scheme.secondary,
        ),
      ),
    );
  }
}

class CatPainter extends CustomPainter {
  final CatMood mood;
  final Color fur;
  final Color lines;
  final Color accent;

  const CatPainter({
    required this.mood,
    required this.fur,
    required this.lines,
    required this.accent,
  });

  // Everything is drawn on a square of 100 x 100.
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    final fill = Paint()..color = fur;
    final pink = Paint()..color = accent;
    final dark = Paint()..color = lines;
    final stroke = Paint()
      ..color = lines
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final isRight in [false, true]) {
      canvas.save();
      if (isRight) {
        canvas.translate(100, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawPath(
        Path()
          ..moveTo(11, 56)
          ..lineTo(14, 14)
          ..quadraticBezierTo(15, 7, 21, 11)
          ..lineTo(50, 30)
          ..close(),
        fill,
      );
      canvas.drawPath(
        Path()
          ..moveTo(20, 34)
          ..lineTo(21, 20)
          ..lineTo(33, 28)
          ..close(),
        pink,
      );
      canvas.restore();
    }
    canvas.drawOval(const Rect.fromLTRB(8, 22, 92, 92), fill);

    for (final x in [32.0, 68.0]) {
      final eye = Rect.fromCenter(center: Offset(x, 54), width: 14, height: 11);
      switch (mood) {
        case CatMood.awake:
          canvas.drawOval(
            Rect.fromCenter(center: Offset(x, 54), width: 9, height: 12),
            dark,
          );
        case CatMood.happy:
          canvas.drawArc(eye, 3.14, 3.14, false, stroke);
        case CatMood.asleep:
          canvas.drawArc(eye, 0, 3.14, false, stroke);
        case CatMood.worried:
          canvas.drawCircle(Offset(x, 54), 5.5, stroke);
      }
    }

    canvas.drawPath(
      Path()
        ..moveTo(46, 64)
        ..lineTo(54, 64)
        ..lineTo(50, 69)
        ..close(),
      dark,
    );
    if (mood == CatMood.worried) {
      canvas.drawArc(
        const Rect.fromLTRB(43, 74, 57, 84),
        3.14,
        3.14,
        false,
        stroke,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(41, 72)
          ..quadraticBezierTo(46, 78, 50, 70)
          ..quadraticBezierTo(54, 78, 59, 72),
        stroke,
      );
    }

    final whiskers = Paint()
      ..color = lines
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(14, 64), const Offset(27, 66), whiskers)
      ..drawLine(const Offset(16, 74), const Offset(28, 72), whiskers)
      ..drawLine(const Offset(86, 64), const Offset(73, 66), whiskers)
      ..drawLine(const Offset(84, 74), const Offset(72, 72), whiskers)
      ..restore();
  }

  @override
  bool shouldRepaint(CatPainter old) =>
      mood != old.mood ||
      fur != old.fur ||
      lines != old.lines ||
      accent != old.accent;
}

/// A large cat with a message instead of the list.
class CatMessage extends StatelessWidget {
  final CatMood mood;
  final String title;
  final String? text;
  final Widget? action;

  const CatMessage({
    super.key,
    required this.mood,
    required this.title,
    this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Cat(mood: mood, size: 120),
            const SizedBox(height: 24),
            Text(title, style: theme.textTheme.headlineSmall),
            if (text case final text?) ...[
              const SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (action case final action?) ...[
              const SizedBox(height: 24),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
