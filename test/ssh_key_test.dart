import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/secret_store.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami/ssh_key_field.dart';

/// Makes a text with the structure of an OpenSSH key, but without a real key.
String _fakeKey([String cipher = 'none']) {
  List<int> field(List<int> bytes) => [0, 0, 0, bytes.length, ...bytes];
  final bytes = [
    ...ascii.encode('openssh-key-v1\x00'),
    ...field(ascii.encode(cipher)),
    ...field(ascii.encode('none')),
    ...field([]),
    ...[0, 0, 0, 1],
    ...field([
      ...field(ascii.encode('ssh-ed25519')),
      ...field([1, 2, 3]),
    ]),
    ...field(List.filled(64, 7)),
  ];
  final lines = RegExp('.{1,70}').allMatches(base64.encode(bytes));
  return [
    '-----BEGIN OPENSSH PRIVATE KEY-----',
    for (final line in lines) line[0]!,
    '-----END OPENSSH PRIVATE KEY-----',
  ].join('\n');
}

final String _key = _fakeKey();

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
    final lines = _key.split('\n');
    final body = lines.sublist(1, lines.length - 1).join();
    for (final text in [
      '\n  ${_key.replaceAll('\n', ' \r\n  ')}\n\n',
      '${lines.first}\n$body\n${lines.last}',
      _key.replaceAll('\n', ' '),
      _key.replaceAll('\n', '\n\n'),
    ]) {
      expect(parsePrivateKey(text, passphrase: ''), '$_key\n');
    }
  });

  test('rejects other texts without showing them', () {
    final lines = _key.split('\n');
    for (final (text, message) in [
      ('ssh-ed25519 YWJj me', 'public key'),
      ('YWJj', 'not a whole'),
      (_key.substring(0, 45), 'not a whole'),
      ('', 'not a whole'),
      ('${lines.first}\nYWJj\n${lines.last}', 'damaged'),
      ('${lines.first}\n${lines[1]}\n${lines.last}', 'damaged'),
    ]) {
      expect(
        () => parsePrivateKey(text, passphrase: ''),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', contains(message))
              .having((e) => e.message, 'secret', isNot(contains('YWJj'))),
        ),
      );
    }
  });

  test('asks for a passphrase only if the key has it', () {
    final encrypted = _fakeKey('aes256-ctr');
    const pem =
        '-----BEGIN RSA PRIVATE KEY-----\n'
        'Proc-Type: 4,ENCRYPTED\n\n'
        'YWJj\n'
        '-----END RSA PRIVATE KEY-----';
    for (final key in [encrypted, pem]) {
      expect(
        () => parsePrivateKey(key, passphrase: ''),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('has a passphrase'),
          ),
        ),
      );
      expect(parsePrivateKey(key, passphrase: 'cat'), '$key\n');
    }
    expect(parsePrivateKey(_key, passphrase: 'cat'), '$_key\n');
    expect(
      () => parsePrivateKey(
        _fakeKey('chacha20-poly1305@openssh.com'),
        passphrase: 'cat',
      ),
      throwsFormatException,
    );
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
      final key = parsePrivateKey(
        file.readAsStringSync(),
        passphrase: passphrase,
      );
      expect(key, file.readAsStringSync());
      expect(
        publicKeyOf(key).trim(),
        File('${file.path}.pub').readAsStringSync().trim(),
      );
    }
    expect(
      () => publicKeyOf(_key.replaceAll('OPENSSH', 'RSA')),
      throwsFormatException,
    );
  });

  testWidgets('saves and removes a pasted key', (tester) async {
    final secrets = _MemorySecrets();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [secretStoreProvider.overrideWithValue(secrets)],
        child: const MaterialApp(
          localizationsDelegates: Texts.localizationsDelegates,
          home: Scaffold(body: SshKeyField()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('private key'));

    await tester.enterText(field, 'ssh-ed25519 YWJj me');
    await tester.tap(find.text('Save key'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This is a public key'), findsOneWidget);
    expect(secrets.values, isEmpty);

    final key = _fakeKey('aes256-ctr');
    await tester.enterText(field, key);
    await tester.tap(find.text('Save key'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This key has a passphrase'), findsOneWidget);
    expect(secrets.values, isEmpty);

    await tester.enterText(find.byKey(const ValueKey('passphrase')), 'cat');
    await tester.tap(find.text('Save key'));
    await tester.pumpAndSettle();
    expect(secrets.values, {
      Secret.sshKey: '$key\n',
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
        localizationsDelegates: Texts.localizationsDelegates,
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
