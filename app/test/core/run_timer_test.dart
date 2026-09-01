import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/run_timer.dart';

void main() {
  group('RunTimer', () {
    test('一時停止中の時間を積算しない', () {
      final timer = RunTimer();
      final start = DateTime.utc(2026);

      timer.start(start);
      timer.pause(start.add(const Duration(seconds: 10)));
      timer.resume(start.add(const Duration(seconds: 30)));

      expect(
        timer.elapsed(start.add(const Duration(seconds: 40))),
        const Duration(seconds: 20),
      );
    });

    test('停止時に一時停止中なら経過時間を増やさない', () {
      final timer = RunTimer();
      final start = DateTime.utc(2026);

      timer.start(start);
      timer.pause(start.add(const Duration(seconds: 10)));

      expect(
        timer.stop(start.add(const Duration(seconds: 100))),
        const Duration(seconds: 10),
      );
    });

    test('復元時の経過時間から再開できる', () {
      final timer = RunTimer()
        ..restore(
          runningSince: DateTime.utc(2026, 1, 1, 0, 1),
          elapsedBeforePause: const Duration(seconds: 30),
          paused: false,
        );

      expect(
        timer.elapsed(DateTime.utc(2026, 1, 1, 0, 2)),
        const Duration(seconds: 90),
      );
    });
  });
}
