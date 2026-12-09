import 'dart:io';

import 'package:crypto/crypto.dart';

/// Provides SHA-256 integrity calculations for original
/// and derived audio files.
///
/// This service reads file contents without modifying them.
/// Checksums establish content integrity, not authenticity
/// or clinical validity.
class AudioIntegrityService {
  const AudioIntegrityService();

  /// Calculates the SHA-256 checksum of an existing file.
  ///
  /// Uses a stream rather than loading the entire recording
  /// into memory.
  Future<String> calculateFileChecksum(
    String filePath,
  ) async {
    final file = File(filePath);

    if (!await file.exists()) {
      throw FileSystemException(
        'Cannot calculate checksum: file does not exist.',
        filePath,
      );
    }

    final digest = await sha256
        .bind(
          file.openRead(),
        )
        .first;

    return digest.toString();
  }

  /// Calculates the SHA-256 checksum of in-memory bytes.
  String calculateBytesChecksum(List<int> bytes) {
    for (final byte in bytes) {
      if (byte < 0 || byte > 255) {
        throw ArgumentError(
          'Checksum input must contain valid bytes.',
        );
      }
    }

    return sha256.convert(bytes).toString();
  }

  /// Checks whether a string is a valid SHA-256
  /// hexadecimal checksum.
  bool isValidChecksum(String checksum) {
    return checksum.length == 64 &&
        RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(checksum);
  }

  /// Compares two valid SHA-256 checksums.
  ///
  /// Hexadecimal letter casing does not affect equality.
  bool checksumsMatch(
    String first,
    String second,
  ) {
    if (!isValidChecksum(first)) {
      throw ArgumentError.value(
        first,
        'first',
        'Invalid SHA-256 checksum.',
      );
    }

    if (!isValidChecksum(second)) {
      throw ArgumentError.value(
        second,
        'second',
        'Invalid SHA-256 checksum.',
      );
    }

    return first.toLowerCase() == second.toLowerCase();
  }

  /// Verifies a file against a previously calculated
  /// reference checksum.
  Future<bool> verifyFileChecksum({
    required String filePath,
    required String expectedChecksum,
  }) async {
    if (!isValidChecksum(expectedChecksum)) {
      throw ArgumentError.value(
        expectedChecksum,
        'expectedChecksum',
        'Invalid SHA-256 checksum.',
      );
    }

    final actualChecksum = await calculateFileChecksum(filePath);

    return checksumsMatch(
      actualChecksum,
      expectedChecksum,
    );
  }
}
