import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// How to sign in to a server with a repository.
///
/// `sshKey` is a path to a private key. Without it, `savedKey` is used, and
/// then keys from settings of SSH. Secrets are read only for addresses that
/// need them, because the OS can ask the user about it.
typedef GitAccess = ({
  String? sshKey,
  Future<SshKey?> Function() savedKey,
  Future<String?> Function() token,
});

/// One attempt to connect to [url]. It has only simple values, because it is
/// sent to another isolate.
///
/// If there is a [user], but no [key] and no [token], the SSH agent is used.
typedef GitLogin = ({String url, String? user, SshKey? key, String? token});

final RegExp _notEncrypted = RegExp('^(http|git)://', caseSensitive: false);
final RegExp _scpAddress = RegExp(r'^(?:([^@/:]+)@)?([^@/:]{2,}):(?!//)(.+)$');

/// Returns attempts to make for [address], the best one first.
///
/// Throws a [SyncException] if the connection would not be encrypted.
///
/// libgit2 does not read "~/.ssh/config", so `ssh -G` is asked about it.
/// Commands for a proxy are not supported.
Future<List<GitLogin>> loginsOf(
  String address,
  GitAccess access,
  Map<String, String> environment,
) async {
  if (_notEncrypted.hasMatch(address.trimLeft())) {
    throw const SyncException(
      'This address is not encrypted. Use an address that starts with '
      'https://, or an SSH address',
    );
  }
  if (address.startsWith('https://')) {
    final token = await access.token();
    if (token == null) {
      return [(url: address, user: null, key: null, token: null)];
    }
    final user = Uri.tryParse(address)?.userInfo.split(':').first ?? '';
    // GitHub and GitLab accept any name with a token.
    return [
      (
        url: address,
        user: user.isEmpty ? 'git' : user,
        key: null,
        token: token,
      ),
    ];
  }

  final (String?, String, int?, String) parts;
  if (address.startsWith('ssh://')) {
    final uri = Uri.parse(address);
    final user = uri.userInfo.split(':').first;
    parts = (
      user.isEmpty ? null : user,
      uri.host,
      uri.hasPort ? uri.port : null,
      uri.path,
    );
  } else if (_scpAddress.firstMatch(address) case final match?) {
    parts = (match[1], match[2]!, null, match[3]!);
  } else {
    return [(url: address, user: null, key: null, token: null)];
  }

  final (name, host, port, path) = parts;
  final settings = await _sshSettings(host, environment);
  final user = name ?? settings['user']?.first ?? 'git';
  final realHost = settings['hostname']?.first ?? host;
  final realPort = port ?? int.tryParse(settings['port']?.first ?? '') ?? 22;
  final url = path.startsWith('/')
      ? 'ssh://$user@$realHost:$realPort$path'
      : realPort == 22
      ? '$user@$realHost:$path'
      : '[$user@$realHost:$realPort]:$path';

  final savedKey = access.sshKey == null ? await access.savedKey() : null;
  if (savedKey != null) {
    return [(url: url, user: user, key: savedKey, token: null)];
  }

  final files = switch (access.sshKey) {
    final key? => [key],
    null => settings['identityfile'] ?? const <String>[],
  };
  final logins = <GitLogin>[];
  for (final file in files) {
    final key = File(_expandHome(file, environment));
    if (!await key.exists()) {
      if (access.sshKey != null) {
        throw FileSystemException('There is no SSH key', key.path);
      }
      continue;
    }
    logins.add((
      url: url,
      user: user,
      key: (text: await key.readAsString(), passphrase: ''),
      token: null,
    ));
  }
  if (access.sshKey == null && environment['SSH_AUTH_SOCK'] != null) {
    logins.add((url: url, user: user, key: null, token: null));
  }
  return logins;
}

/// Returns settings of SSH for [host], or nothing if there is no `ssh`.
Future<Map<String, List<String>>> _sshSettings(
  String host,
  Map<String, String> environment,
) async {
  if (Platform.isAndroid || Platform.isIOS || host.startsWith('-')) {
    return const {};
  }
  final ProcessResult result;
  try {
    result = await Process.run('ssh', ['-G', host], environment: environment);
  } on ProcessException {
    return const {};
  }
  final settings = <String, List<String>>{};
  for (final line in '${result.stdout}'.split('\n')) {
    final space = line.indexOf(' ');
    if (space == -1) continue;
    settings
        .putIfAbsent(line.substring(0, space), () => [])
        .add(line.substring(space + 1).trim());
  }
  return settings;
}

String _expandHome(String path, Map<String, String> environment) {
  final home = environment['HOME'] ?? environment['USERPROFILE'];
  return home != null && path.startsWith('~/')
      ? p.join(home, path.substring(2))
      : path;
}

/// Returns the server of an SSH address made by [loginsOf], with the port if it
/// is not 22. Returns `null` for other addresses.
String? hostOf(String url) {
  if (url.startsWith('ssh://')) {
    final uri = Uri.parse(url);
    return !uri.hasPort || uri.port == 22
        ? uri.host
        : '${uri.host}:${uri.port}';
  }
  if (RegExp(r'^\[[^@]+@([^\]]+)\]:').firstMatch(url) case final match?) {
    return match[1];
  }
  return _scpAddress.firstMatch(url)?[2];
}
