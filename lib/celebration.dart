import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';

/// How many tasks were completed since the start. Every change is an effect.
final completionEffectProvider = NotifierProvider<CompletionEffect, int>(
  CompletionEffect.new,
);

class CompletionEffect extends Notifier<int> {
  @override
  int build() => 0;

  /// Vibrates and shows what is chosen in the settings.
  void play() {
    switch (ref.read(settingsProvider).of(AppSettings.completionEffect)) {
      case CompletionEffectKind.calm:
        HapticFeedback.lightImpact();
      case CompletionEffectKind.celebration:
        HapticFeedback.mediumImpact();
        state++;
      case CompletionEffectKind.none:
        break;
    }
  }
}

/// Shows paws and a happy cat over [child].
class Celebration extends ConsumerStatefulWidget {
  final Widget child;

  const Celebration({super.key, required this.child});

  @override
  ConsumerState<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends ConsumerState<Celebration>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  int _purrs = 0;

  @override
  void initState() {
    super.initState();
    _animation.addListener(_purr);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  /// The cat purrs with short vibrations.
  void _purr() {
    final purrs = (_animation.value * 12).floor();
    if (purrs > _purrs && purrs < 12) HapticFeedback.selectionClick();
    _purrs = purrs;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(completionEffectProvider, (_, _) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _animation.forward(from: 0);
      }
    });
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _animation,
                builder: (context, _) => _animation.isAnimating
                    ? _buildPaws(context, _animation.value)
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaws(BuildContext context, double value) {
    final scheme = Theme.of(context).colorScheme;
    // The same places every time, so nothing jumps between frames.
    final random = Random(7);
    return Opacity(
      opacity: value < 0.7 ? 1 : (1 - value) / 0.3,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            for (var i = 0; i < 18; i++)
              Positioned(
                left: random.nextDouble() * (box.maxWidth - 32),
                top:
                    box.maxHeight * (value * 1.4 - random.nextDouble() * 0.6) -
                    32,
                child: Transform.rotate(
                  angle: random.nextDouble() * 2 - 1,
                  child: Icon(
                    Icons.pets,
                    size: 32,
                    color: i.isEven ? scheme.primary : scheme.secondary,
                  ),
                ),
              ),
            Center(
              child: Transform.translate(
                // Trembles from purring.
                offset: Offset(sin(value * 90) * 1.5, 0),
                child: const Cat(mood: CatMood.happy, size: 120),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
