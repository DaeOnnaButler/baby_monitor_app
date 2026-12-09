import 'dart:io';
import 'dart:typed_data';

import '../../models/audio/wav_file_info.dart';
import '../../core/audio/audio_inspection_exceptions.dart';

/// Inspects standard little-endian RIFF/WAVE integer PCM files.
///
/// Reads headers without loading the entire audio recording
/// into memory or modifying the original file.
class WavInspectionService {
  const WavInspectionService();

  Future<WavFileInfo> inspectFile(String filePath) async {
    final file = File(filePath);
    final reader = await file.open(mode: FileMode.read);

    try {
      final fileSize = await reader.length();

      if (fileSize < 12) {
        throw const InvalidAudioStructureException(
          'File is too small for a RIFF/WAVE header.',
        );
      }

      final header = await _readExactly(reader, 12);

      final containerIdentifier = _identifier(header, 0);

      if (containerIdentifier == 'RIFX' ||
          containerIdentifier == 'RF64' ||
          containerIdentifier == 'BW64') {
        throw UnsupportedAudioFormatException(
          'Unsupported WAV container: $containerIdentifier.',
        );
      }

      if (containerIdentifier != 'RIFF') {
        throw const InvalidAudioStructureException(
          'Unsupported or invalid RIFF container.',
        );
      }

      if (_identifier(header, 8) != 'WAVE') {
        throw const InvalidAudioStructureException(
          'The RIFF container is not a WAVE file.',
        );
      }

      final headerData = ByteData.sublistView(header);

      final riffSize = headerData.getUint32(
        4,
        Endian.little,
      );

      final riffEnd = riffSize + 8;

      if (riffEnd < 12 || riffEnd > fileSize) {
        throw const InvalidAudioStructureException(
          'Invalid RIFF container size.',
        );
      }

      int? audioFormatCode;
      int? numChannels;
      int? sampleRate;
      int? byteRate;
      int? blockAlign;
      int? bitsPerSample;

      int? dataOffset;
      int? dataSizeBytes;

      var position = 12;

      while (position < riffEnd) {
        if (riffEnd - position < 8) {
          throw const InvalidAudioStructureException(
            'Incomplete WAV chunk header.',
          );
        }

        await reader.setPosition(position);

        final chunkHeader = await _readExactly(
          reader,
          8,
        );

        final chunkId = _identifier(
          chunkHeader,
          0,
        );

        final chunkHeaderData = ByteData.sublistView(chunkHeader);

        final chunkSize = chunkHeaderData.getUint32(
          4,
          Endian.little,
        );

        final chunkDataOffset = position + 8;

        final chunkEnd = chunkDataOffset + chunkSize;

        // RIFF chunks with odd payload sizes
        // require one padding byte.
        final paddedChunkEnd = chunkEnd + (chunkSize.isOdd ? 1 : 0);

        if (chunkEnd > riffEnd || paddedChunkEnd > riffEnd) {
          throw const InvalidAudioStructureException(
            'WAV chunk exceeds the RIFF boundary.',
          );
        }

        if (chunkId == 'fmt ') {
          if (audioFormatCode != null) {
            throw const InvalidAudioStructureException(
              'Duplicate WAV format chunk.',
            );
          }

          if (chunkSize < 16) {
            throw const InvalidAudioStructureException(
              'WAV format chunk is incomplete.',
            );
          }

          final formatBytes = await _readExactly(reader, 16);

          final formatData = ByteData.sublistView(formatBytes);

          audioFormatCode = formatData.getUint16(
            0,
            Endian.little,
          );

          numChannels = formatData.getUint16(
            2,
            Endian.little,
          );

          sampleRate = formatData.getUint32(
            4,
            Endian.little,
          );

          byteRate = formatData.getUint32(
            8,
            Endian.little,
          );

          blockAlign = formatData.getUint16(
            12,
            Endian.little,
          );

          bitsPerSample = formatData.getUint16(
            14,
            Endian.little,
          );

          if (audioFormatCode != 1) {
            throw UnsupportedAudioFormatException(
              'Unsupported WAV encoding: '
              '$audioFormatCode. '
              'Only integer PCM is supported.',
            );
          }
        } else if (chunkId == 'data') {
          if (dataOffset != null) {
            throw const InvalidAudioStructureException(
              'Duplicate WAV audio data chunk.',
            );
          }

          if (audioFormatCode == null) {
            throw const InvalidAudioStructureException(
              'WAV format chunk must precede audio data.',
            );
          }

          dataOffset = chunkDataOffset;
          dataSizeBytes = chunkSize;
        }

        // Unknown chunks are skipped without
        // allocating memory for their contents.
        position = paddedChunkEnd;
      }

      if (audioFormatCode == null ||
          numChannels == null ||
          sampleRate == null ||
          byteRate == null ||
          blockAlign == null ||
          bitsPerSample == null) {
        throw const InvalidAudioStructureException(
          'Required WAV format chunk is missing.',
        );
      }

      if (dataOffset == null || dataSizeBytes == null) {
        throw const InvalidAudioStructureException(
          'Required WAV audio data chunk is missing.',
        );
      }

      try {
        return WavFileInfo(
          audioFormatCode: audioFormatCode,
          sampleRate: sampleRate,
          numChannels: numChannels,
          bitsPerSample: bitsPerSample,
          byteRate: byteRate,
          blockAlign: blockAlign,
          dataOffset: dataOffset,
          dataSizeBytes: dataSizeBytes,
          fileSizeBytes: fileSize,
        );
      } on ArgumentError catch (error) {
        throw InvalidAudioStructureException(
          'Invalid WAV technical properties: $error',
        );
      }
    } finally {
      await reader.close();
    }
  }

  Future<Uint8List> _readExactly(
    RandomAccessFile reader,
    int count,
  ) async {
    final result = Uint8List(count);

    var offset = 0;

    while (offset < count) {
      final bytesRead = await reader.readInto(
        result,
        offset,
        count,
      );

      if (bytesRead == 0) {
        throw const InvalidAudioStructureException(
          'Unexpected end of WAV file.',
        );
      }

      offset += bytesRead;
    }

    return result;
  }

  String _identifier(
    Uint8List bytes,
    int offset,
  ) {
    return String.fromCharCodes(
      bytes.sublist(offset, offset + 4),
    );
  }
}
