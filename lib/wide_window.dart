import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';

/// Whether there is a place for both menus next to the content.
///
/// The screen of a phone on its side is also wide, but it is too low.
bool isWideWindow(BuildContext context, WidgetRef ref) {
  final size = MediaQuery.sizeOf(context);
  return ref.setting(AppSettings.adaptToWidth) &&
      size.width >= 840 &&
      size.height >= 480;
}
