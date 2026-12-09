import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/services/audio/audio_integrity_service.dart';

void main() {
  const service = AudioIntegrityService();

  late Directory temporaryDirectory;

  const emptyChecksum = 'e3b0c44298fc1c149afbf4c8996fb924'
      '27ae41e4649b934ca495991b7852b855';

  const abcChecksum = 'ba7816bf8f01cfea414140de5dae2223'
      'b00361a396177a9cb410ff61f20015ad';

  final originalBytes = List<int>.generate(
    4096,
    (index) => index % 256,
  );

  Future<File> createFile(
    String name,
    List<int> bytes,
  ) async {
    final file = File(
      '${temporaryDirectory.path}/$name',
    );

    await file.writeAsBytes(
      bytes,
      flush: true,
    );

    return file;
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_integrity_test_',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('SHA-256 byte checksum calculation', () {
    test('matches the known empty input checksum', () {
      expect(
        service.calculateBytesChecksum([]),
        emptyChecksum,
      );
    });

    test('matches the known abc checksum', () {
      expect(
        service.calculateBytesChecksum(
          utf8.encode('abc'),
        ),
        abcChecksum,
      );
    });

    test('produces a 64-character checksum', () {
      final checksum = service.calculateBytesChecksum(
        originalBytes,
      );

      expect(checksum.length, 64);
    });

    test('produces lowercase hexadecimal output', () {
      final checksum = service.calculateBytesChecksum(
        originalBytes,
      );

      expect(
        RegExp(r'^[a-f0-9]{64}$').hasMatch(checksum),
        isTrue,
      );
    });

    test('identical bytes produce identical checksums', () {
      final first = service.calculateBytesChecksum(
        originalBytes,
      );

      final second = service.calculateBytesChecksum(
        List<int>.of(originalBytes),
      );

      expect(first, second);
    });

    test('changing one byte changes the checksum', () {
      final modified = List<int>.of(
        originalBytes,
      );

      modified[0] = 255;

      expect(
        service.calculateBytesChecksum(modified),
        isNot(
          service.calculateBytesChecksum(
            originalBytes,
          ),
        ),
      );
    });

    test('byte order affects the checksum', () {
      expect(
        service.calculateBytesChecksum([1, 2, 3]),
        isNot(
          service.calculateBytesChecksum([3, 2, 1]),
        ),
      );
    });

    test('rejects negative byte values', () {
      expect(
        () => service.calculateBytesChecksum([-1]),
        throwsArgumentError,
      );
    });

    test('rejects byte values greater than 255', () {
      expect(
        () => service.calculateBytesChecksum([256]),
        throwsArgumentError,
      );
    });

    test('does not modify the input bytes', () {
      final bytes = List<int>.of(originalBytes);

      service.calculateBytesChecksum(bytes);

      expect(bytes, originalBytes);
    });
  });

  group('File checksum calculation', () {
    test('matches the known checksum of a file', () async {
      final file = await createFile(
        'known.txt',
        utf8.encode('abc'),
      );

      expect(
        await service.calculateFileChecksum(
          file.path,
        ),
        abcChecksum,
      );
    });

    test('file and byte checksums agree', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      expect(
        await service.calculateFileChecksum(
          file.path,
        ),
        service.calculateBytesChecksum(
          originalBytes,
        ),
      );
    });

    test('supports empty files', () async {
      final file = await createFile(
        'empty.wav',
        [],
      );

      expect(
        await service.calculateFileChecksum(
          file.path,
        ),
        emptyChecksum,
      );
    });

    test('rejects missing files', () async {
      final path = '${temporaryDirectory.path}/missing.wav';

      await expectLater(
        service.calculateFileChecksum(path),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('does not modify the original file', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      await service.calculateFileChecksum(
        file.path,
      );

      expect(
        await file.readAsBytes(),
        originalBytes,
      );
    });

    test('filename does not affect the checksum', () async {
      final first = await createFile(
        'original.wav',
        originalBytes,
      );

      final second = await createFile(
        'renamed.mp3',
        originalBytes,
      );

      expect(
        await service.calculateFileChecksum(
          first.path,
        ),
        await service.calculateFileChecksum(
          second.path,
        ),
      );
    });

    test('supports larger files using streamed reads', () async {
      final bytes = List<int>.generate(
        2 * 1024 * 1024,
        (index) => index % 256,
      );

      final file = await createFile(
        'large_recording.wav',
        bytes,
      );

      expect(
        await service.calculateFileChecksum(
          file.path,
        ),
        service.calculateBytesChecksum(bytes),
      );
    });
  });

  group('Checksum validation', () {
    test('accepts valid lowercase checksums', () {
      expect(
        service.isValidChecksum(abcChecksum),
        isTrue,
      );
    });

    test('accepts valid uppercase checksums', () {
      expect(
        service.isValidChecksum(
          abcChecksum.toUpperCase(),
        ),
        isTrue,
      );
    });

    test('rejects empty checksums', () {
      expect(
        service.isValidChecksum(''),
        isFalse,
      );
    });

    test('rejects short checksums', () {
      expect(
        service.isValidChecksum('abc123'),
        isFalse,
      );
    });

    test('rejects checksums longer than 64 characters', () {
      expect(
        service.isValidChecksum('${abcChecksum}a'),
        isFalse,
      );
    });

    test('rejects nonhexadecimal characters', () {
      expect(
        service.isValidChecksum(
          List.filled(64, 'z').join(),
        ),
        isFalse,
      );
    });

    test('rejects surrounding whitespace', () {
      expect(
        service.isValidChecksum(' $abcChecksum'),
        isFalse,
      );

      expect(
        service.isValidChecksum('$abcChecksum\n'),
        isFalse,
      );
    });
  });

  group('Checksum comparison', () {
    test('identical checksums match', () {
      expect(
        service.checksumsMatch(
          abcChecksum,
          abcChecksum,
        ),
        isTrue,
      );
    });

    test('comparison is case insensitive', () {
      expect(
        service.checksumsMatch(
          abcChecksum,
          abcChecksum.toUpperCase(),
        ),
        isTrue,
      );
    });

    test('different checksums do not match', () {
      expect(
        service.checksumsMatch(
          abcChecksum,
          emptyChecksum,
        ),
        isFalse,
      );
    });

    test('rejects an invalid first checksum', () {
      expect(
        () => service.checksumsMatch(
          'invalid',
          abcChecksum,
        ),
        throwsArgumentError,
      );
    });

    test('rejects an invalid second checksum', () {
      expect(
        () => service.checksumsMatch(
          abcChecksum,
          'invalid',
        ),
        throwsArgumentError,
      );
    });
  });

  group('File integrity verification', () {
    test('verifies an unchanged file', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      final checksum = await service.calculateFileChecksum(
        file.path,
      );

      expect(
        await service.verifyFileChecksum(
          filePath: file.path,
          expectedChecksum: checksum,
        ),
        isTrue,
      );
    });

    test('detects modified file contents', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      final checksum = await service.calculateFileChecksum(
        file.path,
      );

      final modified = List<int>.of(
        originalBytes,
      );

      modified[0] = 255;

      await file.writeAsBytes(
        modified,
        flush: true,
      );

      expect(
        await service.verifyFileChecksum(
          filePath: file.path,
          expectedChecksum: checksum,
        ),
        isFalse,
      );
    });

    test('detects appended bytes', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      final checksum = await service.calculateFileChecksum(
        file.path,
      );

      await file.writeAsBytes(
        [10, 20, 30],
        mode: FileMode.append,
        flush: true,
      );

      expect(
        await service.verifyFileChecksum(
          filePath: file.path,
          expectedChecksum: checksum,
        ),
        isFalse,
      );
    });

    test('detects truncated files', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      final checksum = await service.calculateFileChecksum(
        file.path,
      );

      await file.writeAsBytes(
        originalBytes.sublist(0, 100),
        flush: true,
      );

      expect(
        await service.verifyFileChecksum(
          filePath: file.path,
          expectedChecksum: checksum,
        ),
        isFalse,
      );
    });

    test('accepts uppercase reference checksums', () async {
      final file = await createFile(
        'known.txt',
        utf8.encode('abc'),
      );

      expect(
        await service.verifyFileChecksum(
          filePath: file.path,
          expectedChecksum: abcChecksum.toUpperCase(),
        ),
        isTrue,
      );
    });

    test('rejects invalid reference checksums', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      await expectLater(
        service.verifyFileChecksum(
          filePath: file.path,
          expectedChecksum: 'invalid',
        ),
        throwsArgumentError,
      );
    });

    test('reports missing files during verification', () async {
      await expectLater(
        service.verifyFileChecksum(
          filePath: '${temporaryDirectory.path}/missing.wav',
          expectedChecksum: abcChecksum,
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('verification does not modify file contents', () async {
      final file = await createFile(
        'original.wav',
        originalBytes,
      );

      final checksum = await service.calculateFileChecksum(
        file.path,
      );

      await service.verifyFileChecksum(
        filePath: file.path,
        expectedChecksum: checksum,
      );

      expect(
        await file.readAsBytes(),
        originalBytes,
      );
    });
  });
}
