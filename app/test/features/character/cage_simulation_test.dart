import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/features/character/cage_simulation.dart';

void main() {
  for (final count in [1, 4]) {
    test('$count匹が10分間、内側で距離を保ち、毎分全員が歩く', () {
      final simulation = CageSimulation(count: count, random: Random(42));
      final travelled = List.filled(count, 0.0);
      for (var frame = 0; frame < 36000; frame++) {
        final before = simulation.residents.map((r) => r.position).toList();
        simulation.advance(1 / 60);
        for (var i = 0; i < count; i++) {
          final position = simulation.residents[i].position;
          travelled[i] += position.distanceTo(before[i]);
          expect(position.x, inInclusiveRange(-.78, .78));
          expect(position.y, inInclusiveRange(.08, .92));
          for (var j = 0; j < i; j++) {
            expect(
              CageSimulation.distance(
                position,
                simulation.residents[j].position,
              ),
              greaterThanOrEqualTo(.52),
            );
          }
        }
        if ((frame + 1) % 3600 == 0) {
          for (final distance in travelled) {
            expect(distance, greaterThan(.1));
          }
          travelled.fillRange(0, count, 0);
        }
      }
    });
  }

  test('同じseedで位置・状態・向きを再現する', () {
    CageSimulation create() => CageSimulation(count: 4, random: Random(7));
    final a = create();
    final b = create();
    for (var i = 0; i < 600; i++) {
      a.advance(0.1);
      b.advance(0.1);
      for (var j = 0; j < 4; j++) {
        expect(a.residents[j].position, b.residents[j].position);
        expect(a.residents[j].motion, b.residents[j].motion);
        expect(a.residents[j].facesLeft, b.residents[j].facesLeft);
      }
    }
  });
}
