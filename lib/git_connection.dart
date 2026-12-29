import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:git2dart/git2dart.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/git_access.dart';
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Keys of SSH servers that are not in "~/.ssh/known_hosts".
///
/// A host has a port if it is not the usual one: `example.com:2222`.
abstract interface class HostKeys {
  /// Returns the trusted fingerprint of [host], as `SHA256:...`.
  String? fingerprintOf(String host);

  /// Asks the user whether to trust [host] with a new [fingerprint].
  Future<bool> confirm(String host, String fingerprint);
}

/// Signs in to Git servers and checks that they can be trusted.
class GitConnection {
  /// Returns how to sign in. It is called before every connection.
  final Future<GitAccess> Function() access;

  /// Without it, only servers from "~/.ssh/known_hosts" are trusted.
  final HostKeys? hostKeys;

  /// How long one connection can work, because changes of tasks wait for it.
  final Duration timeout;

  final Map<String, String> environment;

  GitConnection({
    required this.access,
    this.hostKeys,
    this.timeout = const Duration(minutes: 1),
    Map<String, String>? environment,
  }) : environment = environment ?? Platform.environment;

  /// Tries every way to sign in until [task] succeeds.
  Future<T> run<T>(String name, String address, GitTask<T> task) async {
    final List<GitLogin> logins;
    try {
      logins = await loginsOf(address, await access(), environment);
    } on FileSystemException catch (error) {
      throw SyncException('${error.message}: ${error.path}');
    }
    if (logins.isEmpty) {
      throw SyncException('Choose an SSH key for $address in the settings');
    }
    String? message;
    var isUnknownHost = false;
    for (final login in logins) {
      Future<_Result<T>> start(String? trusted) =>
          _start(login, trusted, task).timeout(
            timeout,
            onTimeout: () => throw OfflineException(
              'git $name did not finish in ${timeout.inSeconds} s',
            ),
          );
      final host = hostOf(login.url);
      var (result, failure, unknown) = await start(
        host == null ? null : hostKeys?.fingerprintOf(host),
      );
      if ((host, hostKeys, unknown) case (
        final host?,
        final hostKeys?,
        final fingerprint?,
      )) {
        if (!await hostKeys.confirm(host, fingerprint)) {
          throw SyncException('The server $host is not trusted');
        }
        (result, failure, _) = await start(fingerprint);
      }
      if (failure == null) return result as T;
      // The first way is the main one, so its error is more useful.
      message ??= failure;
      isUnknownHost |= unknown != null && hostKeys == null;
    }
    if (!isUnknownHost && isNetworkFailure(message!)) {
      throw OfflineException('git $name failed: $message');
    }
    throw SyncException(
      isUnknownHost
          ? 'The server is not in ~/.ssh/known_hosts. Connect to it once with '
                'ssh and check its key'
          : 'git $name failed: $message',
    );
  }

  static Future<_Result<T>> _start<T>(
    GitLogin login,
    String? trusted,
    GitTask<T> task,
  ) => Isolate.run(() {
    final (:url, :user, :key, :token) = login;
    // libgit2 for iOS in git2dart_binaries 1.14.1 can read keys only from
    // files. This directory is private and exists only while connecting.
    Directory? keyDirectory;
    String write(String name, String text) {
      final directory = keyDirectory ??= Directory.systemTemp.createTempSync(
        'tasukami_key_',
      );
      final file = File(p.join(directory.path, name))..writeAsStringSync(text);
      return file.path;
    }

    String? unknown;
    try {
      final credentials = switch ((user, key, token)) {
        (null, _, _) => null,
        (final user?, _, final token?) => UserPass(
          username: user,
          password: token,
        ),
        (final user?, final key?, _) when Platform.isIOS => Keypair(
          username: user,
          pubKey: write('key.pub', publicKeyOf(key.text)),
          privateKey: write('key', key.text),
          passPhrase: key.passphrase,
        ),
        (final user?, final key?, _) => KeypairFromMemory(
          username: user,
          pubKey: '',
          privateKey: key.text,
          passPhrase: key.passphrase,
        ),
        (final user?, _, _) => KeypairFromAgent(user),
      };
      bool check(
        GitCertificate certificate,
        String host, {
        required bool valid,
      }) {
        final hash = certificate.hostkey?.sha256;
        if (valid || hash == null) return valid;
        // The same format as in `ssh`.
        final text = base64.encode(hash).replaceAll('=', '');
        final fingerprint = 'SHA256:$text';
        if (fingerprint == trusted) return true;
        unknown = fingerprint;
        return false;
      }

      final callbacks = Callbacks(
        credentials: credentials,
        certificateCheck: check,
      );
      return (task(url, callbacks), null, null);
    } on GitFailure catch (error) {
      // libssh2 has the same message for all problems with a key.
      final message = error.message.contains('private key file')
          ? 'the SSH key cannot be read. Its passphrase is missing or wrong, '
                'or the key is damaged'
          : error.message;
      return (null, message, unknown);
    } on FormatException catch (error) {
      return (null, error.message, null);
    } finally {
      keyDirectory?.deleteSync(recursive: true);
    }
  });
}

/// Uses the network. Runs in another isolate.
typedef GitTask<T> = T Function(String url, Callbacks callbacks);

/// A value, or a message about an error with the fingerprint of the server if it
/// is unknown.
typedef _Result<T> = (T?, String?, String?);

/// Unlike [LibGit2Error], can be sent from another isolate.
class GitFailure implements Exception {
  final String message;

  const GitFailure(this.message);
}

/// The server is not available now, so it is enough to try again later.
class OfflineException extends SyncException {
  const OfflineException(super.message);
}

/// Whether [message] of libgit2 means that there is no connection.
bool isNetworkFailure(String message) => const [
  'failed to resolve address',
  'failed to connect',
  'could not connect',
  'network is unreachable',
  'no route to host',
  'timed out',
  'timeout',
].any(message.toLowerCase().contains);
