import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/git_access.dart';
import 'package:tasukami/ssh_key.dart';

void main() {
  GitAccess access({String? sshKey, SshKey? savedKey, String? token}) => (
    sshKey: sshKey,
    savedKey: () async => savedKey,
    token: () async => token,
  );

  test('sends a token only with encryption', () async {
    for (final (address, user, token) in [
      ('https://example.com/a.git', 'git', 'secret'),
      ('https://me@example.com/a.git', 'me', 'secret'),
      ('http://example.com/a.git', null, null),
      ('/home/me/a.git', null, null),
    ]) {
      final login = (await loginsOf(
        address,
        access(token: 'secret'),
        const {},
      )).single;
      expect((login.url, login.user, login.token), (address, user, token));
    }
    final login = (await loginsOf(
      'https://a.com/b',
      access(),
      const {},
    )).single;
    expect(login.user, isNull);
  });

  test('uses the chosen SSH key', () async {
    final home = Directory.systemTemp.createTempSync('tasukami_access_');
    addTearDown(() => home.deleteSync(recursive: true));
    File(p.join(home.path, 'key')).writeAsStringSync('private');
    final environment = {'HOME': home.path, 'SSH_AUTH_SOCK': 'agent'};

    for (final (address, url, user) in [
      ('me@git.invalid:a/b.git', 'me@git.invalid:a/b.git', 'me'),
      (
        'ssh://me@git.invalid:2222/a.git',
        'ssh://me@git.invalid:2222/a.git',
        'me',
      ),
    ]) {
      final login = (await loginsOf(
        address,
        access(sshKey: '~/key', token: 'secret'),
        environment,
      )).single;
      expect(
        (login.url, login.user, login.key),
        (url, user, (text: 'private', passphrase: '')),
      );
      expect(login.token, isNull);
    }
    await expectLater(
      loginsOf('me@git.invalid:a', access(sshKey: '~/missing'), environment),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('uses only the saved SSH key, if there is one', () async {
    const key = (text: 'saved', passphrase: 'secret');
    final login = (await loginsOf(
      'me@git.invalid:a.git',
      access(savedKey: key),
      const {'SSH_AUTH_SOCK': 'agent'},
    )).single;
    expect(login.key, key);
  });

  test('returns the server of an address', () {
    expect(hostOf('git@a.com:b.git'), 'a.com');
    expect(hostOf('[git@a.com:2222]:b.git'), 'a.com:2222');
    expect(hostOf('ssh://git@a.com:22/b.git'), 'a.com');
    expect(hostOf('ssh://git@a.com:2222/b.git'), 'a.com:2222');
    expect(hostOf('https://a.com/b.git'), isNull);
    expect(hostOf('/home/me/a.git'), isNull);
  });
}
