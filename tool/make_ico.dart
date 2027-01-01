// Puts PNG images into an icon for Windows:
//
//   dart run tool/make_ico.dart app_icon.ico 16.png 32.png 256.png
import 'dart:io';
import 'dart:typed_data';

const _headerSize = 6;
const _entrySize = 16;

void main(List<String> arguments) {
  final [output, ...sources] = arguments;
  final images = [for (final path in sources) File(path).readAsBytesSync()];
  final header = ByteData(_headerSize + _entrySize * images.length)
    ..setUint16(2, 1, Endian.little) // The type: an icon.
    ..setUint16(4, images.length, Endian.little);
  var offset = header.lengthInBytes;
  for (final (index, image) in images.indexed) {
    // The size is in the first chunk of PNG.
    final width = ByteData.sublistView(image).getUint32(16);
    final start = _headerSize + _entrySize * index;
    header
      ..setUint8(start, width % 256) // 0 means 256.
      ..setUint8(start + 1, width % 256)
      ..setUint16(start + 4, 1, Endian.little) // Planes.
      ..setUint16(start + 6, 32, Endian.little) // Bits in a pixel.
      ..setUint32(start + 8, image.length, Endian.little)
      ..setUint32(start + 12, offset, Endian.little);
    offset += image.length;
  }
  final result = BytesBuilder()..add(header.buffer.asUint8List());
  images.forEach(result.add);
  File(output).writeAsBytesSync(result.takeBytes());
}
