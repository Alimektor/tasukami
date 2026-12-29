// Run by tool/make_icons.sh with `flutter test`, which provides dart:ui.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/catppuccin.dart';

void main() {
  test('render icons', () async {
    final directory = Platform.environment['ICON_DIR']!;
    // macOS does not round icons itself, unlike iOS.
    await _render('$directory/square.png', inset: 0, radius: 0);
    await _render('$directory/rounded.png', inset: 100, radius: 185);
  });
}

Future<void> _render(
  String path, {
  required double inset,
  required double radius,
}) async {
  const size = 1024.0;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  final background = const Rect.fromLTWH(0, 0, size, size).deflate(inset);
  canvas.drawRRect(
    RRect.fromRectAndRadius(background, Radius.circular(radius)),
    Paint()..color = Palette.mocha.base,
  );
  final cat = background.width * 0.7;
  canvas.translate((size - cat) / 2, (size - cat) / 2);
  CatPainter(
    mood: CatMood.happy,
    fur: Palette.mocha.mauve,
    lines: Palette.mocha.crust,
    accent: Palette.mocha.pink,
  ).paint(canvas, Size.square(cat));
  final image = await recorder.endRecording().toImage(1024, 1024);
  final data = await image.toByteData(format: ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
}
