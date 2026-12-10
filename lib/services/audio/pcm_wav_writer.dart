import 'dart:io';
import 'dart:typed_data';

import '../../models/audio/filtered_audio_chunk.dart';
import '../../models/audio/wav_output_config.dart';

/// Incrementally writes integer PCM WAV audio.
///
/// Output is staged in a temporary directory until
/// the WAV header and audio data are finalized.
class PcmWavWriter {
  static const int headerSize = 44;
  static const int maximumUint32 = 0xFFFFFFFF;
  static const int maximumUint16 = 0xFFFF;

  final String outputPath;
  final int sampleRate;
  final int numChannels;
  final WavOutputConfig config;

  final Directory _temporaryDirectory;
  final File _temporaryFile;
  final RandomAccessFile _handle;

  int _writtenFrames = 0;
  int _writtenDataBytes = 0;
  int _clippedSampleCount = 0;
  int _saturatedSampleCount = 0;

  bool _closed = false;
  bool _finalized = false;
  bool _failed = false;
  bool _busy = false;

  PcmWavWriter._({
    required this.outputPath,
    required this.sampleRate,
    required this.numChannels,
    required this.config,
    required Directory temporaryDirectory,
    required File temporaryFile,
    required RandomAccessFile handle,
  })  : _temporaryDirectory = temporaryDirectory,
        _temporaryFile = temporaryFile,
        _handle = handle;

  static Future<PcmWavWriter> open({
    required String outputPath,
    required int sampleRate,
    required int numChannels,
    WavOutputConfig? config,
  }) async {
    final effectiveConfig = config ?? WavOutputConfig();

    if (outputPath.trim().isEmpty) {
      throw ArgumentError(
        'Output path cannot be empty.',
      );
    }

    if (!outputPath.toLowerCase().endsWith('.wav')) {
      throw ArgumentError(
        'Output file must use the WAV extension.',
      );
    }

    if (sampleRate <= 0 || sampleRate > maximumUint32) {
      throw ArgumentError(
        'Invalid WAV sample rate.',
      );
    }

    if (numChannels <= 0 || numChannels > maximumUint16) {
      throw ArgumentError(
        'Invalid WAV channel count.',
      );
    }

    final blockAlign = effectiveConfig.blockAlign(numChannels);

    final byteRate = effectiveConfig.byteRate(
      sampleRate: sampleRate,
      numChannels: numChannels,
    );

    if (blockAlign > maximumUint16 || byteRate > maximumUint32) {
      throw ArgumentError(
        'WAV format exceeds header field limits.',
      );
    }

    final destination = File(outputPath).absolute;

    if (await FileSystemEntity.type(
          destination.path,
          followLinks: false,
        ) !=
        FileSystemEntityType.notFound) {
      throw FileSystemException(
        'Output path already exists.',
        destination.path,
      );
    }

    if (!await destination.parent.exists()) {
      throw FileSystemException(
        'Output directory does not exist.',
        destination.parent.path,
      );
    }

    final temporaryDirectory = await destination.parent.createTemp(
      '.soundscope_wav_',
    );

    final temporaryFile = File(
      '${temporaryDirectory.path}'
      '${Platform.pathSeparator}audio.tmp',
    );

    RandomAccessFile? handle;

    try {
      handle = await temporaryFile.open(
        mode: FileMode.write,
      );

      final writer = PcmWavWriter._(
        outputPath: destination.path,
        sampleRate: sampleRate,
        numChannels: numChannels,
        config: effectiveConfig,
        temporaryDirectory: temporaryDirectory,
        temporaryFile: temporaryFile,
        handle: handle,
      );

      await handle.writeFrom(
        writer._buildHeader(0),
      );

      return writer;
    } catch (_) {
      try {
        await handle?.close();
      } catch (_) {}

      try {
        await temporaryDirectory.delete(
          recursive: true,
        );
      } catch (_) {}

      rethrow;
    }
  }

  int get writtenFrames => _writtenFrames;

  int get writtenSampleCount => writtenFrames * numChannels;

  int get writtenDataBytes => _writtenDataBytes;

  int get clippedSampleCount => _clippedSampleCount;

  int get saturatedSampleCount => _saturatedSampleCount;

  bool get isClosed => _closed;

  bool get isFinalized => _finalized;

  bool get hasFailed => _failed;

  int get bitsPerSample => config.bitsPerSample;

  int get blockAlign => config.blockAlign(numChannels);

  int get byteRate => config.byteRate(
        sampleRate: sampleRate,
        numChannels: numChannels,
      );

  double get durationSeconds => writtenFrames / sampleRate;

  void _ensureWritable() {
    if (_closed || _finalized || _failed || _busy) {
      throw StateError(
        'WAV writer is not available for writing.',
      );
    }
  }

  Uint8List _buildHeader(int dataSize) {
    final padding = dataSize.isOdd ? 1 : 0;
    final riffSize = 36 + dataSize + padding;

    if (dataSize < 0 || dataSize > maximumUint32 || riffSize > maximumUint32) {
      throw StateError(
        'Audio exceeds the standard RIFF WAV size limit.',
      );
    }

    final header = ByteData(headerSize);

    void writeText(int offset, String value) {
      final units = value.codeUnits;

      for (var i = 0; i < units.length; i++) {
        header.setUint8(offset + i, units[i]);
      }
    }

    writeText(0, 'RIFF');

    header.setUint32(
      4,
      riffSize,
      Endian.little,
    );

    writeText(8, 'WAVE');
    writeText(12, 'fmt ');

    header.setUint32(16, 16, Endian.little);

    // Audio format code 1 = integer PCM.
    header.setUint16(20, 1, Endian.little);

    header.setUint16(
      22,
      numChannels,
      Endian.little,
    );

    header.setUint32(
      24,
      sampleRate,
      Endian.little,
    );

    header.setUint32(
      28,
      byteRate,
      Endian.little,
    );

    header.setUint16(
      32,
      blockAlign,
      Endian.little,
    );

    header.setUint16(
      34,
      bitsPerSample,
      Endian.little,
    );

    writeText(36, 'data');

    header.setUint32(
      40,
      dataSize,
      Endian.little,
    );

    return header.buffer.asUint8List();
  }

  /// Writes one contiguous block of filtered audio.
  Future<void> writeChunk(
    FilteredAudioChunk chunk,
  ) async {
    _ensureWritable();

    if (chunk.sampleRate != sampleRate) {
      throw ArgumentError(
        'Chunk sample rate does not match output.',
      );
    }

    if (chunk.numChannels != numChannels) {
      throw ArgumentError(
        'Chunk channel count does not match output.',
      );
    }

    if (chunk.startFrame != _writtenFrames) {
      throw StateError(
        'Noncontiguous output frames. '
        'Expected $_writtenFrames, '
        'received ${chunk.startFrame}.',
      );
    }

    if (chunk.isEmpty) {
      return;
    }

    final samples = chunk.samples;

    final additionalBytes = samples.length * config.bytesPerSample;

    final newDataSize = _writtenDataBytes + additionalBytes;

    final padding = newDataSize.isOdd ? 1 : 0;

    if (36 + newDataSize + padding > maximumUint32) {
      throw StateError(
        'Output exceeds the standard RIFF WAV size limit.',
      );
    }

    _busy = true;

    try {
      final encoded = ByteData(additionalBytes);

      var clipped = 0;
      var saturated = 0;

      final scale = 1 << (bitsPerSample - 1);

      for (var i = 0; i < samples.length; i++) {
        var sample = samples[i];

        if (!sample.isFinite) {
          throw ArgumentError(
            'Audio samples must be finite.',
          );
        }

        if (sample < -1.0 || sample > 1.0) {
          if (!config.allowsClipping) {
            throw StateError(
              'Filtered audio exceeds the normalized '
              'amplitude range. Output was rejected.',
            );
          }

          sample = sample.clamp(-1.0, 1.0).toDouble();

          clipped++;
        }

        var integerSample = (sample * scale).round();

        if (integerSample > config.maximumIntegerValue) {
          integerSample = config.maximumIntegerValue;

          saturated++;
        }

        if (integerSample < config.minimumIntegerValue) {
          integerSample = config.minimumIntegerValue;

          saturated++;
        }

        final offset = i * config.bytesPerSample;

        switch (bitsPerSample) {
          case 16:
            encoded.setInt16(
              offset,
              integerSample,
              Endian.little,
            );
            break;

          case 24:
            encoded.setUint8(
              offset,
              integerSample & 0xFF,
            );

            encoded.setUint8(
              offset + 1,
              (integerSample >> 8) & 0xFF,
            );

            encoded.setUint8(
              offset + 2,
              (integerSample >> 16) & 0xFF,
            );
            break;

          case 32:
            encoded.setInt32(
              offset,
              integerSample,
              Endian.little,
            );
            break;

          default:
            throw StateError(
              'Unsupported output bit depth.',
            );
        }
      }

      await _handle.writeFrom(
        encoded.buffer.asUint8List(),
      );

      _writtenFrames += chunk.frameCount;
      _writtenDataBytes = newDataSize;
      _clippedSampleCount += clipped;
      _saturatedSampleCount += saturated;
    } catch (_) {
      _failed = true;
      rethrow;
    } finally {
      _busy = false;
    }
  }

  /// Finalizes the WAV header and publishes the file.
  ///
  /// Existing destination files are never intentionally
  /// replaced.
  Future<File> finalize({
    int? expectedFrameCount,
  }) async {
    _ensureWritable();

    _busy = true;

    var destinationCreated = false;

    final destination = File(outputPath);

    try {
      if (expectedFrameCount != null && expectedFrameCount != _writtenFrames) {
        throw StateError(
          'Unexpected output frame count. '
          'Expected $expectedFrameCount, '
          'wrote $_writtenFrames.',
        );
      }

      if (_writtenFrames == 0) {
        throw StateError(
          'Cannot finalize an empty audio recording.',
        );
      }

      // RIFF chunks must end on an even byte boundary.
      if (_writtenDataBytes.isOdd) {
        await _handle.writeByte(0);
      }

      await _handle.setPosition(0);

      await _handle.writeFrom(
        _buildHeader(_writtenDataBytes),
      );

      await _handle.flush();

      await _handle.close();

      _closed = true;

      final expectedFileSize =
          headerSize + _writtenDataBytes + (_writtenDataBytes.isOdd ? 1 : 0);

      final actualFileSize = await _temporaryFile.length();

      if (actualFileSize != expectedFileSize) {
        throw StateError(
          'Unexpected finalized WAV file size.',
        );
      }

      if (await FileSystemEntity.type(
            outputPath,
            followLinks: false,
          ) !=
          FileSystemEntityType.notFound) {
        throw FileSystemException(
          'Output path already exists.',
          outputPath,
        );
      }

      // Exclusive creation prevents an existing file
      // from being silently overwritten.
      await destination.create(exclusive: true);

      destinationCreated = true;

      await _temporaryFile.rename(outputPath);

      _finalized = true;

      await _cleanupTemporaryDirectory();

      return destination;
    } catch (_) {
      _failed = true;

      if (destinationCreated && !_finalized) {
        try {
          await destination.delete();
        } catch (_) {}
      }

      await _closeAndCleanup();

      rethrow;
    } finally {
      _busy = false;
    }
  }

  /// Discards an unfinished output.
  ///
  /// A successfully finalized recording is retained.
  Future<void> abort() async {
    if (_busy) {
      throw StateError(
        'Cannot abort during an active write.',
      );
    }

    if (_finalized) {
      return;
    }

    await _closeAndCleanup();
  }

  Future<void> _closeAndCleanup() async {
    if (!_closed) {
      try {
        await _handle.close();
      } finally {
        _closed = true;

        await _cleanupTemporaryDirectory();
      }
    } else {
      await _cleanupTemporaryDirectory();
    }
  }

  Future<void> _cleanupTemporaryDirectory() async {
    try {
      if (await _temporaryDirectory.exists()) {
        await _temporaryDirectory.delete(
          recursive: true,
        );
      }
    } catch (_) {
      // Cleanup is best effort.
      // Stale temporary files can be removed later.
    }
  }
}
