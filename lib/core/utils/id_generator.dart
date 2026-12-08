import 'dart:math';

class IdGenerator {
  IdGenerator._();

  static final Random _random = Random.secure();

  static String generate({String prefix = 'id'}) {
    final bytes = List<int>.generate(
      16,
      (_) => _random.nextInt(256),
    );

    final randomPart =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

    return '${prefix}_$randomPart';
  }

  static String pregnancyId() {
    return generate(prefix: 'pregnancy');
  }

  static String babyId() {
    return generate(prefix: 'baby');
  }

  static String recordingId() {
    return generate(prefix: 'recording');
  }

  static String wellnessEntryId() {
    return generate(prefix: 'wellness');
  }

  static String audioSessionId() {
    return generate(prefix: 'audio_session');
  }
}
