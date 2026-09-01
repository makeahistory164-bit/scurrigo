String formatDistance(double meters) {
  final safeMeters = meters.isFinite
      ? meters.clamp(0.0, double.infinity).toDouble()
      : 0.0;
  return '${(safeMeters / 1000).toStringAsFixed(2)} km';
}
