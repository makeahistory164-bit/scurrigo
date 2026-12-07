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

  void expectRanges(CageSimulation simulation, int selected) {
    for (var i = 0; i < simulation.residents.length; i++) {
      final near = simulation.residents.length == 1 || i == selected;
      expect(
        simulation.residents[i].position.y,
        inInclusiveRange(near ? .55 : .08, near ? .92 : .45),
      );
    }
  }

  test('初期配置と歩行後は選択中が手前、他が奥、1匹でも手前', () {
    for (final count in [1, 4]) {
      final simulation = CageSimulation(count: count, random: Random(42));
      expectRanges(simulation, 0);
      simulation.advance(60);
      expectRanges(simulation, 0);
    }
  });

  test('待機・正面向きでも選択切り替えから2秒以内に歩き、瞬間移動しない', () {
    for (final motion in [CageMotion.resting, CageMotion.front]) {
      final simulation = CageSimulation(count: 4, random: Random(42));
      for (final resident in simulation.residents) {
        resident.motion = motion;
        resident.remaining = 10;
      }
      final before = simulation.residents.map((r) => r.position).toList();
      simulation.select(3);
      expect(simulation.residents.map((r) => r.position), before);
      simulation.advance(1.9);
      expect(simulation.residents[0].position, isNot(before[0]));
      expect(simulation.residents[3].position, isNot(before[3]));
      simulation.advance(118.1);
      expectRanges(simulation, 3);
    }
  });

  test('静止配置は選択変更を反映し、正面向きで重ならない', () {
    final simulation = CageSimulation(count: 4, random: Random(42));
    simulation.advance(5);
    for (final selected in [0, 3, 1, 2]) {
      simulation.select(selected, still: true);
      simulation.arrangeStill();
      expectRanges(simulation, selected);
      for (var i = 0; i < 4; i++) {
        expect(simulation.residents[i].motion, CageMotion.front);
        expect(simulation.residents[i].facesLeft, isFalse);
        for (var j = 0; j < i; j++) {
          expect(
            CageSimulation.distance(
              simulation.residents[i].position,
              simulation.residents[j].position,
            ),
            greaterThanOrEqualTo(.52),
          );
        }
      }
    }
  });

  test('繰り返しすれ違っても距離を保ち毎分全員が動く', () {
    for (final seed in [5, 7, 42]) {
      final simulation = CageSimulation(count: 4, random: Random(seed));
      final travelled = List.filled(4, 0.0);
      for (var frame = 0; frame < 36000; frame++) {
        if (frame % 7200 == 0) simulation.select((frame ~/ 7200) % 4);
        final before = simulation.residents.map((r) => r.position).toList();
        simulation.advance(1 / 60);
        for (var i = 0; i < 4; i++) {
          travelled[i] += before[i].distanceTo(
            simulation.residents[i].position,
          );
          for (var j = 0; j < i; j++) {
            expect(
              CageSimulation.distance(
                simulation.residents[i].position,
                simulation.residents[j].position,
              ),
              greaterThanOrEqualTo(.52),
            );
          }
        }
        if ((frame + 1) % 3600 == 0) {
          expect(travelled, everyElement(greaterThan(.1)));
          travelled.fillRange(0, 4, 0);
        }
        if ((frame + 1) % 7200 == 0) {
          expectRanges(simulation, (frame ~/ 7200) % 4);
        }
      }
    }
  });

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
