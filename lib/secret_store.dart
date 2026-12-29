import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum Secret {
  /// A token for a Git server with an HTTPS address.
  token('git_token'),

  /// The text of a private SSH key. It is used only on mobile, because there
  /// is no "~/.ssh" there.
  sshKey('git_ssh_key'),
  sshPassphrase('git_ssh_passphrase');

  final String key;

  const Secret(this.key);
}

/// Keeps secrets in the secure storage of the OS.
final secretStoreProvider = Provider<SecretStore>((ref) => const SecretStore());

class SecretStore {
  static const _storage = FlutterSecureStorage(
    // Another keychain requires a signature of a registered developer.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  const SecretStore();

  Future<String?> read(Secret secret) =>
      _run(() => _storage.read(key: secret.key));

  /// Saves [value], or removes the secret if it is empty.
  Future<void> write(Secret secret, String value) => _run(
    () => value.isEmpty
        ? _storage.delete(key: secret.key)
        : _storage.write(key: secret.key, value: value),
  );

  static Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (error) {
      throw FormatException(
        'The secure storage is not available: ${error.message ?? error.code}',
      );
    }
  }
}
