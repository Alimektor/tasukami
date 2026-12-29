import 'dart:convert';
import 'dart:typed_data';

/// The text of a private SSH key. An empty [passphrase] means that the key is
/// not encrypted.
typedef SshKey = ({String text, String passphrase});

final RegExp _privateKey = RegExp(
  r'^-----BEGIN ((?:[A-Z]+ )*PRIVATE KEY)-----\s([^]+)\s-----END \1-----$',
);

/// Returns the text of a private key as it must be in a file.
///
/// Repairs keys in the OpenSSH format with lost line ends. Throws a
/// [FormatException] if [text] is something else or if [passphrase] is
/// necessary. The message never has the text, because it can be a secret.
String parsePrivateKey(String text, {required String passphrase}) {
  final key = text
      .replaceAll('\r', '')
      .split('\n')
      .map((line) => line.trim())
      .join('\n')
      .trim();
  if (key.startsWith(RegExp('(ssh|ecdsa|sk)-'))) {
    throw const FormatException(
      'This is a public key. Paste the private one, from the file without .pub',
    );
  }
  final match = _privateKey.firstMatch(key);
  if (match == null) {
    throw const FormatException(
      'This is not a whole private key. Copy it together with the lines BEGIN '
      'and END',
    );
  }

  final type = match[1]!;
  final isOpenSsh = type.startsWith('OPENSSH');
  final cipher = isOpenSsh ? _readOpenSsh(match[2]!).cipher : null;
  final isEncrypted = isOpenSsh ? cipher != 'none' : key.contains('ENCRYPTED');
  if (isEncrypted && passphrase.isEmpty) {
    throw const FormatException('This key has a passphrase. Enter it below');
  }
  if (cipher != null && cipher.startsWith('chacha20')) {
    throw const FormatException(
      'The cipher of this key is not supported. Change it in a copy of the '
      'key: ssh-keygen -p -Z aes256-ctr -f key',
    );
  }
  if (!isOpenSsh) return '$key\n';

  // libssh2 cannot read long lines.
  final body = match[2]!.replaceAll(RegExp(r'\s'), '');
  final lines = RegExp('.{1,70}').allMatches(body).map((line) => line[0]);
  return [
    '-----BEGIN $type-----',
    ...lines,
    '-----END $type-----',
    '',
  ].join('\n');
}

/// Returns the public part of a private key, as in a file with ".pub".
///
/// It is not encrypted, but only the OpenSSH format has it. Throws a
/// [FormatException] for other formats.
String publicKeyOf(String privateKey) {
  final match = _privateKey.firstMatch(privateKey.trim());
  if (match == null || !match[1]!.startsWith('OPENSSH')) {
    throw const FormatException(
      'Only keys in the OpenSSH format work on this device. Convert a copy of '
      'the key: ssh-keygen -p -f key',
    );
  }
  final key = _readOpenSsh(match[2]!).publicKey;
  final typeLength = ByteData.sublistView(key).getUint32(0);
  final type = ascii.decode(Uint8List.sublistView(key, 4, 4 + typeLength));
  return '$type ${base64.encode(key)}\n';
}

/// Reads the part of a key in the OpenSSH format that is not encrypted.
({String cipher, Uint8List publicKey}) _readOpenSsh(String body) {
  const magic = 'openssh-key-v1\x00';
  const damaged = FormatException(
    'The key is damaged: a part of it is missing or changed. Copy it again',
  );
  try {
    final bytes = base64.decode(body.replaceAll(RegExp(r'\s'), ''));
    final data = ByteData.sublistView(bytes);
    if (latin1.decode(Uint8List.sublistView(bytes, 0, magic.length)) != magic) {
      throw damaged;
    }
    var offset = magic.length;
    Uint8List next() {
      final start = offset + 4;
      offset = start + data.getUint32(offset);
      return Uint8List.sublistView(bytes, start, offset);
    }

    final cipher = ascii.decode(next());
    // The name of the function for the passphrase and its options.
    next();
    next();
    offset += 4; // The number of keys, which is always 1.
    final publicKey = next();
    next(); // The private part. It must be whole.
    return (cipher: cipher, publicKey: publicKey);
  } on RangeError {
    throw damaged;
  } on FormatException {
    throw damaged;
  }
}
