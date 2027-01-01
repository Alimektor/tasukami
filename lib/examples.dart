import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Tasks that teach how to use the application.
List<String> _examples() {
  final texts = lookupTexts(const Locale('en'));
  return isDesktop
      ? [
          texts.exampleClickCheckbox,
          texts.exampleClick,
          texts.exampleRightClick,
          texts.exampleAdd,
        ]
      : [
          texts.exampleSwipeRight,
          texts.exampleSwipeLeft,
          texts.exampleTap,
          texts.exampleHold,
        ];
}

/// Returns examples to add if there is no file with tasks. They are added only
/// once, and never if tasks can come from other devices.
final firstTasksProvider = Provider<Future<List<String>> Function()>((ref) {
  return () async {
    final preferences = ref.read(preferencesProvider);
    if (preferences?.getBool(SettingsNotifier.hasExamples) ?? false) return [];
    try {
      final providers = await ref.read(syncProvidersProvider.future);
      if (providers.isNotEmpty) return [];
    } catch (_) {
      return []; // The config is wrong, so nothing is known.
    }
    await preferences?.setBool(SettingsNotifier.hasExamples, true);
    return _examples();
  };
});

extension Examples on Iterable<TaskEntry> {
  /// Examples that the user has not changed.
  Iterable<TaskEntry> get examples {
    final lines = _examples().toSet();
    return where((entry) => lines.contains(entry.line));
  }
}
