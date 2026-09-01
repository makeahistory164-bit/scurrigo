import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/replay/replay_duration.dart';

void main() {
  group('ReplayDuration', () {
    test('距離0mは6秒にする', () {
      expect(ReplayDuration.forDistance(0), const Duration(seconds: 6));
    });

    test('距離に対して単調増加する', () {
      final short = ReplayDuration.forDistance(1000);
      final middle = ReplayDuration.forDistance(5000);
      final long = ReplayDuration.forDistance(10000);

      expect(short < middle, isTrue);
      expect(middle < long, isTrue);
    });

    test('フルマラソン以上は12秒にクランプする', () {
      expect(ReplayDuration.forDistance(42195), const Duration(seconds: 12));
      expect(ReplayDuration.forDistance(100000), const Duration(seconds: 12));
    });
  });
}
