import 'package:git2dart/git2dart.dart' show PlatformSpecific;
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/celebration.dart';
import 'package:tasukami/home_page.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/reminders/local_notifications.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/reminders/reminder_actions.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/style/style_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PlatformSpecific.initialize(); // Certificates of libgit2 on Android.
  final preferences = await SettingsNotifier.open();
  late final ProviderContainer container;
  final notifications = await _openNotifications(
    (action, line) =>
        container.read(reminderActionsProvider).perform(action, line),
  );
  container = ProviderContainer(
    overrides: [
      preferencesProvider.overrideWithValue(preferences),
      notificationsProvider.overrideWithValue(notifications),
    ],
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const TasukamiApp()),
  );
  if (notifications == null) return;
  final actions = container.read(reminderActionsProvider)..listenToBackground();
  final line = await notifications.launchLine();
  if (line == null) return;
  // The form is opened above the main page.
  await WidgetsBinding.instance.endOfFrame;
  await actions.perform(ReminderAction.open, line);
}

/// The application works without notifications too.
Future<LocalNotifications?> _openNotifications(
  ReminderCallback onAction,
) async {
  try {
    return await LocalNotifications.open(
      lookupTexts(const Locale('en')),
      onAction: onAction,
      onBackground: onBackgroundNotification,
    );
  } catch (error) {
    debugPrint('Notifications do not work: $error');
    return null;
  }
}

class TasukamiApp extends ConsumerWidget {
  const TasukamiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themes = ref.watch(themesProvider);
    return MaterialApp(
      title: 'Tasukami',
      navigatorKey: ref.watch(navigatorKeyProvider),
      scaffoldMessengerKey: ref.watch(messengerProvider).key,
      debugShowCheckedModeBanner: false,
      theme: themes.light,
      darkTheme: themes.dark,
      themeMode: ref.setting(AppSettings.theme),
      localizationsDelegates: Texts.localizationsDelegates,
      supportedLocales: Texts.supportedLocales,
      builder: _withTextSize,
      home: const Celebration(child: HomePage()),
    );
  }

  static Widget _withTextSize(BuildContext context, Widget? child) => Consumer(
    builder: (context, ref, _) {
      final textSize = ref.setting(AppSettings.textSize);
      if (textSize == TextSize.normal) return child!;
      // In addition to the size from the system.
      const size = 16.0;
      final scale = MediaQuery.textScalerOf(context).scale(size) / size;
      return MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale * textSize.scale)),
        child: child!,
      );
    },
  );
}
