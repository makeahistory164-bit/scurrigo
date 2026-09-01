class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.altitude,
    this.accuracyMeters,
    this.recordedAt,
  });

  final double latitude;
  final double longitude;
  final double? altitude;
  final double? accuracyMeters;
  final DateTime? recordedAt;

  GeoPoint copyWith({
    double? latitude,
    double? longitude,
    double? altitude,
    double? accuracyMeters,
    DateTime? recordedAt,
  }) {
    return GeoPoint(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitude: altitude ?? this.altitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
