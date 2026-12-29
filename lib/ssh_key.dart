import 'dart:convert';
import 'dart:typed_data';

/// The text of a private SSH key. An empty [passphrase] means that the key is
/// not encrypted.
typedef SshKey = ({String text, String passphrase});

final RegExp _privateKey = RegExp(
  r'^-----BEGIN ((?:[A-Z]+ )*PRIVATE KEY)-----\n[^]+\n-----END \1-----$',
);

/// Returns the text of a private key as it must be in a file.
///
/// Throws a [FormatException] if [text] is something else. The message never
/// has the text, because it can be a secret.
String parsePrivateKey(String text) {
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
  if (!_privateKey.hasMatch(key)) {
    throw const FormatException(
      'This is not a whole private key. Copy it together with the lines BEGIN '
      'and END',
    );
  }
  return '$key\n';
}

/// Returns the public part of a private key, as in a file with ".pub".
///
/// It is not encrypted, but only the OpenSSH format has it. Throws a
/// [FormatException] for other formats.
String publicKeyOf(String privateKey) {
  const unsupported = FormatException(
    'Only keys in the OpenSSH format work on this device. Convert a copy of '
    'the key: ssh-keygen -p -f key',
  );
  final lines = privateKey.trim().split('\n');
  if (!lines.first.contains('OPENSSH')) throw unsupported;
  try {
    final bytes = base64.decode(lines.sublist(1, lines.length - 1).join());
    final data = ByteData.sublistView(bytes);
    var offset = 'openssh-key-v1\x00'.length;
    Uint8List next() {
      final start = offset + 4;
      offset = start + data.getUint32(offset);
      return Uint8List.sublistView(bytes, start, offset);
    }

    // The names of the cipher and of the function for the passphrase, and its
    // options.
    for (var i = 0; i < 3; i++) {
      next();
    }
    offset += 4; // The number of keys, which is always 1.
    final key = next();
    final typeLength = ByteData.sublistView(key).getUint32(0);
    final type = ascii.decode(Uint8List.sublistView(key, 4, 4 + typeLength));
    return '$type ${base64.encode(key)}\n';
  } on RangeError {
    throw unsupported;
  } on FormatException {
    throw unsupported;
  }
}
