import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

Future<void> writeClicks(
  File file,
  int milliseconds,
  List<(int, int)> clicks, {
  bool wave = false,
}) async {
  const samplesPerMs = 8;
  final length = milliseconds * samplesPerMs * 2;
  final header = wave ? 44 : 0;
  final bytes = ByteData(header + length);
  if (wave) {
    bytes
      ..setUint32(0, 0x52494646)
      ..setUint32(4, 36 + length, Endian.little)
      ..setUint32(8, 0x57415645)
      ..setUint32(12, 0x666d7420)
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, 8000, Endian.little)
      ..setUint32(28, 16000, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(36, 0x64617461)
      ..setUint32(40, length, Endian.little);
  }
  for (final (time, gain) in clicks) {
    for (var i = 0; i < 240; i++) {
      final value = gain * math.sin(i * .29) * (240 - i) / 240;
      bytes.setInt16(
        header + (time * samplesPerMs + i) * 2,
        value.round(),
        Endian.little,
      );
    }
  }
  await file.writeAsBytes(bytes.buffer.asUint8List());
}
