import 'audio_engine.dart';

class EncodingOptions {
  const EncodingOptions({
    required this.format,
    required this.sampleRate,
    required this.channels,
    required this.quality,
  });

  factory EncodingOptions.defaults(AudioFormat format, AudioInfo source) {
    final rates = format.sampleRates(source.sampleRate);
    final channels = format.channelCounts(source.channels);
    final rate = rates.contains(source.sampleRate)
        ? source.sampleRate
        : rates.contains(48000)
        ? 48000
        : rates.last;
    final qualities = format.qualities(rate);
    return EncodingOptions(
      format: format,
      sampleRate: rate,
      channels: channels.contains(source.channels) ? source.channels : 2,
      quality: qualities[qualities.length ~/ 2],
    );
  }

  final AudioFormat format;
  final int sampleRate;
  final int channels;
  final int quality;

  void validate(AudioInfo source) {
    if (!format.sampleRates(source.sampleRate).contains(sampleRate) ||
        !format.channelCounts(source.channels).contains(channels) ||
        !format.qualities(sampleRate).contains(quality)) {
      throw const FormatException('Opciones de codificación incompatibles.');
    }
  }

  String get encoder =>
      format == AudioFormat.wav && quality == 24 ? 'pcm_s24le' : format.encoder;

  List<String> get arguments => [
    '-ar',
    '$sampleRate',
    '-ac',
    '$channels',
    ...switch (format) {
      AudioFormat.mp3 || AudioFormat.opus => ['-b:a', '${quality}k'],
      AudioFormat.aac => ['-profile:a', 'aac_low', '-b:a', '${quality}k'],
      AudioFormat.wav => <String>[],
      AudioFormat.flac => ['-compression_level', '$quality'],
      AudioFormat.ogg => ['-q:a', '$quality'],
    },
  ];
}

extension ExportFormat on AudioFormat {
  String get label => switch (this) {
    AudioFormat.aac => 'AAC / M4A',
    AudioFormat.ogg => 'OGG / Vorbis',
    AudioFormat.opus => 'Opus',
    _ => extension.toUpperCase(),
  };

  String get mimeType => switch (this) {
    AudioFormat.mp3 => 'audio/mpeg',
    AudioFormat.wav => 'audio/wav',
    AudioFormat.aac => 'audio/mp4',
    AudioFormat.flac => 'audio/flac',
    AudioFormat.ogg || AudioFormat.opus => 'audio/ogg',
  };

  List<int> sampleRates(int original) => switch (this) {
    AudioFormat.mp3 => [
      8000,
      11025,
      12000,
      16000,
      22050,
      24000,
      32000,
      44100,
      48000,
    ],
    AudioFormat.aac => [
      8000,
      11025,
      12000,
      16000,
      22050,
      24000,
      32000,
      44100,
      48000,
      64000,
      88200,
      96000,
    ],
    AudioFormat.opus => [48000],
    _ => ({
      8000,
      16000,
      22050,
      32000,
      44100,
      48000,
      88200,
      96000,
      192000,
      if (original >= 1000 && original <= 192000) original,
    }.toList()..sort()),
  };

  List<int> channelCounts(int original) => [
    1,
    2,
    if ((this == AudioFormat.wav || this == AudioFormat.flac) &&
        original > 2 &&
        original <= 8)
      original,
  ];

  List<int> qualities(int rate) => switch (this) {
    AudioFormat.mp3 =>
      rate < 32000 ? [32, 64, 96, 128, 160] : [64, 128, 192, 256, 320],
    AudioFormat.aac => rate < 32000 ? [32, 64, 96] : [96, 128, 192, 256],
    AudioFormat.wav => [16, 24],
    AudioFormat.flac => [0, 5, 8],
    AudioFormat.ogg => [3, 5, 8],
    AudioFormat.opus => [48, 96, 160],
  };
}
