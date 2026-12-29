import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/secret_store.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami/ssh_key_field.dart';

const _key =
    '-----BEGIN OPENSSH PRIVATE KEY-----\n'
    'YWJj\n'
    '-----END OPENSSH PRIVATE KEY-----';

class _MemorySecrets extends SecretStore {
  final Map<Secret, String> values = {};

  @override
  Future<String?> read(Secret secret) async => values[secret];

  @override
  Future<void> write(Secret secret, String value) async =>
      value.isEmpty ? values.remove(secret) : values[secret] = value;
}

void main() {
  test('repairs line ends and spaces around lines', () {
    final text = '\n  ${_key.replaceAll('\n', ' \r\n  ')}\n\n';
    expect(parsePrivateKey(text), '$_key\n');
  });

  test('rejects other texts without showing them', () {
    for (final (text, message) in [
      ('ssh-ed25519 YWJj me', 'public key'),
      ('YWJj', 'not a whole'),
      (_key.substring(0, 45), 'not a whole'),
      ('', 'not a whole'),
    ]) {
      expect(
        () => parsePrivateKey(text),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', contains(message))
              .having((e) => e.message, 'secret', isNot(contains('YWJj'))),
        ),
      );
    }
  });

  test('finds the public part of a key', () {
    final directory = Directory.systemTemp.createTempSync('tasukami_key_');
    addTearDown(() => directory.deleteSync(recursive: true));
    for (final (type, passphrase) in [('ed25519', ''), ('rsa', 'secret')]) {
      final file = File(p.join(directory.path, type));
      final result = Process.runSync('ssh-keygen', [
        ...['-q', '-t', type, '-N', passphrase, '-C', '', '-f', file.path],
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final key = parsePrivateKey(file.readAsStringSync());
      expect(
        publicKeyOf(key).trim(),
        File('${file.path}.pub').readAsStringSync().trim(),
      );
    }
    for (final text in [_key, _key.replaceAll('OPENSSH', 'RSA')]) {
      expect(() => publicKeyOf(text), throwsFormatException);
    }
  });

  testWidgets('saves and removes a pasted key', (tester) async {
    final secrets = _MemorySecrets();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [secretStoreProvider.overrideWithValue(secrets)],
        child: const MaterialApp(home: Scaffold(body: SshKeyField())),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('private key'));

    await tester.enterText(field, 'ssh-ed25519 YWJj me');
    await tester.tap(find.text('Save key'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This is a public key'), findsOneWidget);
    expect(secrets.values, isEmpty);

    await tester.enterText(field, _key);
    await tester.enterText(find.byKey(const ValueKey('passphrase')), 'cat');
    await tester.tap(find.text('Save key'));
    await tester.pumpAndSettle();
    expect(secrets.values, {
      Secret.sshKey: '$_key\n',
      Secret.sshPassphrase: 'cat',
    });
    expect(field, findsNothing);

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(secrets.values, isEmpty);
    expect(field, findsOneWidget);
  });

  testWidgets('remembers a trusted server', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final preferences = await SettingsNotifier.open();
    ProviderContainer open() => ProviderContainer.test(
      overrides: [preferencesProvider.overrideWith((ref) => preferences)],
    );
    final container = open();
    final hosts = container.read(knownHostsProvider);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: container.read(navigatorKeyProvider),
        home: const SizedBox(),
      ),
    );

    Future<bool> answer(String fingerprint, String title, String button) async {
      final result = hosts.confirm('a.com', fingerprint);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.text(fingerprint), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      return result;
    }

    expect(await answer('SHA256:a', 'New server', 'Cancel'), isFalse);
    expect(hosts.fingerprintOf('a.com'), isNull);
    expect(await answer('SHA256:a', 'New server', 'Trust'), isTrue);
    expect(open().read(knownHostsProvider).fingerprintOf('a.com'), 'SHA256:a');

    const changed = 'The server key has changed';
    expect(await answer('SHA256:b', changed, 'Cancel'), isFalse);
    expect(hosts.fingerprintOf('a.com'), 'SHA256:a');
  });
}
