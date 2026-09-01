import 'dart:math' as math;

class ReplayDuration {
  static const double minSeconds = 6;
  static const double maxSeconds = 12;
  static const double referenceDistanceMeters = 42195;

  static Duration forDistance(double meters) {
    final safeMeters = meters.isFinite
        ? meters.clamp(0.0, double.infinity).toDouble()
        : 0.0;
    final normalized = safeMeters <= 0
        ? 0.0
        : math.log(safeMeters + 1) / math.log(referenceDistanceMeters + 1);
    final clamped = normalized.clamp(0.0, 1.0).toDouble();
    final seconds = minSeconds + (maxSeconds - minSeconds) * clamped;

    return Duration(milliseconds: (seconds * 1000).round());
  }
}
