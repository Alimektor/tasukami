import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the token for a Git server in the secure storage of the OS.
final tokenStoreProvider = Provider<TokenStore>((ref) => const TokenStore());

class TokenStore {
  static const _key = 'git_token';
  static const _storage = FlutterSecureStorage(
    // Another keychain requires a signature of a registered developer.
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  const TokenStore();

  Future<String?> read() => _run(() => _storage.read(key: _key));

  /// Saves the token, or removes it if it is empty.
  Future<void> write(String token) => _run(
    () => token.isEmpty
        ? _storage.delete(key: _key)
        : _storage.write(key: _key, value: token),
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
