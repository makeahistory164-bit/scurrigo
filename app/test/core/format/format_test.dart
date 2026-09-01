import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/format/distance_format.dart';
import 'package:scurrigo/core/format/duration_format.dart';
import 'package:scurrigo/core/format/pace_format.dart';

void main() {
  group('formatDistance', () {
    test('メートルをkm小数第2位で表示する', () {
      expect(formatDistance(5234), '5.23 km');
      expect(formatDistance(0), '0.00 km');
    });
  });

  group('formatDuration', () {
    test('1時間未満はmm:ssで表示する', () {
      expect(formatDuration(65 * 1000), '01:05');
    });

    test('1時間以上はh:mm:ssで表示する', () {
      expect(formatDuration(3600 * 1000), '1:00:00');
      expect(formatDuration(3723 * 1000), '1:02:03');
    });
  });

  group('formatPace', () {
    test('秒/kmを分/km表示にする', () {
      expect(formatPace(332), '5\'32" /km');
    });

    test('未計算のペースはプレースホルダーを返す', () {
      expect(formatPace(null), '--\'--" /km');
      expect(formatPace(0), '--\'--" /km');
    });
  });
}
