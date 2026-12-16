import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:spin_cut_studio/audio_engine/advanced_audio.dart';

void main() {
  test('Detecta un pulso de 120 BPM y rechaza el silencio', () async {
    final work = await Directory.systemTemp.createTemp('tempo-test-');
    addTearDown(() => work.delete(recursive: true));
    const rate = 8000;
    final file = File('${work.path}/tempo.pcm');
    final samples = ByteData(rate * 12 * 2);
    await file.writeAsBytes(samples.buffer.asUint8List());
    expect(await estimatePcmTempo(file, rate), isNull);
    for (var frame = 0; frame < rate * 12; frame += rate ~/ 2) {
      for (var index = 0; index < 80; index++) {
        samples.setInt16(
          (frame + index) * 2,
          index.isEven ? 12000 : -12000,
          Endian.little,
        );
      }
    }
    await file.writeAsBytes(samples.buffer.asUint8List());
    expect(await estimatePcmTempo(file, rate), 120);
  });
}
