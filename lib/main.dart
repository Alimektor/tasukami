import 'package:git2dart/git2dart.dart' show PlatformSpecific;
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_list_page.dart';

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
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(settingsProvider).themeMode,
      localizationsDelegates: Texts.localizationsDelegates,
      supportedLocales: Texts.supportedLocales,
      home: const TaskListPage(),
    );
  }
}
