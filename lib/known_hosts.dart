import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/settings_provider.dart';

/// Shows dialogs that do not belong to one page.
final navigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(),
);

/// Remembers SSH servers that the user trusts. It replaces
/// "~/.ssh/known_hosts" on mobile.
final knownHostsProvider = Provider<HostKeys>(KnownHosts.new);

class KnownHosts implements HostKeys {
  final Ref _ref;
  final Map<String, String> _hosts;

  KnownHosts(this._ref) : _hosts = _load(_ref.read(preferencesProvider));

  static Map<String, String> _load(SharedPreferencesWithCache? preferences) {
    final text = preferences?.getString(SettingsNotifier.knownHosts);
    return text == null ? {} : Map.from(jsonDecode(text) as Map);
  }

  @override
  String? fingerprintOf(String host) => _hosts[host];

  @override
  Future<bool> confirm(String host, String fingerprint) async {
    final context = _ref.read(navigatorKeyProvider).currentContext;
    if (context == null) return false;
    final isTrusted = await showDialog<bool>(
      context: context,
      builder: (context) => _HostDialog(
        host: host,
        fingerprint: fingerprint,
        isChanged: fingerprintOf(host) != null,
      ),
    );
    if (isTrusted != true) return false;
    _hosts[host] = fingerprint;
    await _ref
        .read(preferencesProvider)
        ?.setString(SettingsNotifier.knownHosts, jsonEncode(_hosts));
    return true;
  }
}

class _HostDialog extends StatelessWidget {
  final String host;
  final String fingerprint;
  final bool isChanged;

  const _HostDialog({
    required this.host,
    required this.fingerprint,
    required this.isChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        isChanged
            ? Texts.of(context).serverChanged
            : Texts.of(context).newServer,
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Text(
            isChanged
                ? Texts.of(context).serverChangedHelp(host)
                : Texts.of(context).compareFingerprint(host),
          ),
          SelectableText(fingerprint),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(Texts.of(context).cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(Texts.of(context).trust),
        ),
      ],
    );
  }
}
