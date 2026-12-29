import 'package:git2dart/git2dart.dart' show PlatformSpecific;
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/celebration.dart';
import 'package:tasukami/home_page.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PlatformSpecific.initialize(); // Certificates of libgit2 on Android.
  final preferences = await SettingsNotifier.open();
  runApp(
    ProviderScope(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
      child: const TasukamiApp(),
    ),
  );
}

class TasukamiApp extends ConsumerWidget {
  const TasukamiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Tasukami',
      navigatorKey: ref.watch(navigatorKeyProvider),
      scaffoldMessengerKey: ref.watch(messengerProvider).key,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.setting(AppSettings.theme),
      localizationsDelegates: Texts.localizationsDelegates,
      supportedLocales: Texts.supportedLocales,
      builder: _withTextSize,
      home: const Celebration(child: HomePage()),
    );
  }

  static Widget _withTextSize(BuildContext context, Widget? child) => Consumer(
    builder: (context, ref, _) {
      if (ref.setting(AppSettings.textSize) == TextSize.normal) return child!;
      // In addition to the size from the system.
      const size = 16.0;
      final scale = MediaQuery.textScalerOf(context).scale(size) / size;
      return MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale * 1.2)),
        child: child!,
      );
    },
  );
}
