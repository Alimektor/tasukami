import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';

/// Shows dialogs and pages that do not belong to one page.
final navigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(),
);

final messengerProvider = Provider<Messenger>((ref) => Messenger());

/// Shows short messages above any page.
class Messenger {
  final key = GlobalKey<ScaffoldMessengerState>();

  void show(String message, {VoidCallback? onUndo}) {
    final state = key.currentState;
    if (state == null) return;
    state
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          persist: false,
          action: onUndo == null
              ? null
              : SnackBarAction(
                  label: Texts.of(state.context).undo,
                  onPressed: onUndo,
                ),
        ),
      );
  }
}
