import 'dart:collection';
import 'dart:math' as math;

/// Bounded history of microphone amplitude readings.
///
/// Values represent digital signal levels in dBFS,
/// not calibrated environmental sound pressure.
class LiveAmplitudeBuffer {
  final int capacity;
  final double minimumDb;

  final Queue<double> _readings = Queue<double>();

  LiveAmplitudeBuffer({
    this.capacity = 100,
    this.minimumDb = -60.0,
  }) {
    if (capacity <= 0) {
      throw ArgumentError.value(capacity, 'capacity');
    }

    if (!minimumDb.isFinite || minimumDb >= 0) {
      throw ArgumentError.value(minimumDb, 'minimumDb');
    }
  }

  int get length => _readings.length;

  bool get isEmpty => _readings.isEmpty;

  bool get hasReadings => _readings.isNotEmpty;

  double? get latestDb => isEmpty ? null : _readings.last;

  List<double> get readings => List<double>.unmodifiable(_readings);

  List<double> get normalizedReadings => List<double>.unmodifiable(
        _readings.map(normalizeDb),
      );

  double normalizeDb(double db) {
    final bounded = db.clamp(minimumDb, 0.0).toDouble();

    return math.pow(10.0, bounded / 20.0).toDouble();
  }

  bool add(double db) {
    if (db.isNaN || db == double.infinity) {
      return false;
    }

    final bounded = db.clamp(minimumDb, 0.0).toDouble();

    if (_readings.length >= capacity) {
      _readings.removeFirst();
    }

    _readings.addLast(bounded);

    return true;
  }

  void clear() {
    _readings.clear();
  }
}
