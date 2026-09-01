import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:scurrigo/features/run/location_service.dart';

void main() {
  group('GeolocatorLocationService', () {
    test('位置ソースがアイドル状態でも変換後streamをcancelできる', () async {
      final sourceCancelled = Completer<void>();
      final source = StreamController<Position>(
        onCancel: sourceCancelled.complete,
      );
      final transformed = GeolocatorLocationService.transformPositionStream(
        source.stream,
      );

      final subscription = transformed.listen((_) {});

      await expectLater(
        subscription.cancel().timeout(const Duration(milliseconds: 100)),
        completes,
      );
      expect(sourceCancelled.isCompleted, isTrue);
    });

    test('1秒未満の位置更新を間引く', () async {
      final source = StreamController<Position>();
      final received = <RunLocation>[];
      final subscription = GeolocatorLocationService.transformPositionStream(
        source.stream,
      ).listen(received.add);

      final timestamp = DateTime.utc(2026);
      source
        ..add(_position(timestamp))
        ..add(_position(timestamp.add(const Duration(milliseconds: 999))))
        ..add(_position(timestamp.add(const Duration(seconds: 1))));
      await pumpEventQueue();

      expect(received, hasLength(2));
      expect(received.first.recordedAt, timestamp);
      expect(
        received.last.recordedAt,
        timestamp.add(const Duration(seconds: 1)),
      );
      await subscription.cancel();
      await source.close();
    });
  });
}

Position _position(DateTime timestamp) {
  return Position(
    longitude: 139,
    latitude: 35,
    timestamp: timestamp,
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    hasAccuracy: true,
  );
}
