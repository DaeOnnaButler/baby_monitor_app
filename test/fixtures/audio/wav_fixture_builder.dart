import 'dart:math' as math;
import 'dart:typed_data';

/// Generates deterministic synthetic WAV files.
///
/// These fixtures contain artificial signals,
/// not maternal or fetal recordings.
class WavFixtureBuilder {
  static Uint8List chunk(
    String identifier,
    List<int> payload,
  ) {
    if (identifier.length != 4) {
      throw ArgumentError(
        'Chunk identifier must contain four characters.',
      );
    }

    final padding = payload.length.isOdd ? 1 : 0;

    final result = Uint8List(
      8 + payload.length + padding,
    );

    result.setRange(
      0,
      4,
      identifier.codeUnits,
    );

    final header = ByteData.sublistView(result);

    header.setUint32(
      4,
      payload.length,
      Endian.little,
    );

    result.setRange(
      8,
      8 + payload.length,
      payload,
    );

    return result;
  }

  static Uint8List formatChunk({
    int audioFormatCode = 1,
    int sampleRate = 44100,
    int numChannels = 1,
    int bitsPerSample = 16,
    int? blockAlign,
    int? byteRate,
  }) {
    final alignment = blockAlign ?? numChannels * (bitsPerSample ~/ 8);

    final rate = byteRate ?? sampleRate * alignment;

    final format = ByteData(16);

    format.setUint16(
      0,
      audioFormatCode,
      Endian.little,
    );

    format.setUint16(
      2,
      numChannels,
      Endian.little,
    );

    format.setUint32(
      4,
      sampleRate,
      Endian.little,
    );

    format.setUint32(
      8,
      rate,
      Endian.little,
    );

    format.setUint16(
      12,
      alignment,
      Endian.little,
    );

    format.setUint16(
      14,
      bitsPerSample,
      Endian.little,
    );

    return chunk(
      'fmt ',
      format.buffer.asUint8List(),
    );
  }

  static Uint8List riff(
    List<Uint8List> chunks,
  ) {
    final payload = BytesBuilder();

    payload.add('WAVE'.codeUnits);

    for (final item in chunks) {
      payload.add(item);
    }

    return chunk(
      'RIFF',
      payload.toBytes(),
    );
  }

  static Uint8List pcmWav({
    int sampleRate = 44100,
    int numChannels = 1,
    int bitsPerSample = 16,
    int frameCount = 44100,
    List<Uint8List> beforeFormat = const [],
    List<Uint8List> beforeData = const [],
    List<Uint8List> afterData = const [],
  }) {
    final bytesPerFrame = numChannels * (bitsPerSample ~/ 8);

    final audio = Uint8List(
      frameCount * bytesPerFrame,
    );

    // Unsigned 8-bit PCM silence is centered at 128.
    if (bitsPerSample == 8) {
      audio.fillRange(0, audio.length, 128);
    }

    return riff([
      ...beforeFormat,
      formatChunk(
        sampleRate: sampleRate,
        numChannels: numChannels,
        bitsPerSample: bitsPerSample,
      ),
      ...beforeData,
      chunk('data', audio),
      ...afterData,
    ]);
  }

  static Uint8List sineWave({
    int sampleRate = 44100,
    int numChannels = 1,
    double frequency = 440,
    double amplitude = 0.5,
    Duration duration = const Duration(seconds: 1),
  }) {
    if (sampleRate <= 0 || numChannels <= 0) {
      throw ArgumentError(
        'Invalid sample rate or channel count.',
      );
    }

    if (!frequency.isFinite || frequency <= 0 || frequency >= sampleRate / 2) {
      throw ArgumentError(
        'Frequency must be below Nyquist.',
      );
    }

    if (!amplitude.isFinite || amplitude < 0 || amplitude > 1) {
      throw ArgumentError(
        'Amplitude must be between zero and one.',
      );
    }

    if (duration.isNegative) {
      throw ArgumentError(
        'Duration cannot be negative.',
      );
    }

    final frameCount =
        (sampleRate * duration.inMicroseconds / Duration.microsecondsPerSecond)
            .round();

    final samples = ByteData(
      frameCount * numChannels * 2,
    );

    for (var frame = 0; frame < frameCount; frame++) {
      final time = frame / sampleRate;

      final value = (math.sin(
                2 * math.pi * frequency * time,
              ) *
              amplitude *
              32767)
          .round();

      for (var channel = 0; channel < numChannels; channel++) {
        final offset = (frame * numChannels + channel) * 2;

        samples.setInt16(
          offset,
          value,
          Endian.little,
        );
      }
    }

    return riff([
      formatChunk(
        sampleRate: sampleRate,
        numChannels: numChannels,
        bitsPerSample: 16,
      ),
      chunk(
        'data',
        samples.buffer.asUint8List(),
      ),
    ]);
  }
}
