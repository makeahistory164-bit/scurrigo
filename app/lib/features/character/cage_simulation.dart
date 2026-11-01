import 'dart:math';

enum CageMotion { walking, resting, front }

/// x は左右 u、y は奥行き v。画面サイズに依存しない。
class CageResident {
  CageResident(this.position) : destination = position;

  Point<double> position;
  Point<double> destination;
  CageMotion motion = CageMotion.front;
  bool facesLeft = false;
  double remaining = 0;
  double frameTime = 0;
}

class CageSimulation {
  CageSimulation({required int count, required this.random}) : residents = [] {
    for (var i = 0; i < count; i++) {
      Point<double>? point;
      for (var attempt = 0; attempt < 500; attempt++) {
        final candidate = Point(
          random.nextDouble() * 1.5 - .75,
          .15 + random.nextDouble() * .75,
        );
        if (residents.every(
          (r) => distance(r.position, candidate) >= separation,
        )) {
          point = candidate;
          break;
        }
      }
      if (point == null) throw StateError('ケージに配置できません');
      residents.add(
        CageResident(point)..remaining = 1 + random.nextDouble() * 2,
      );
    }
  }

  static const separation = .52;
  final Random random;
  final List<CageResident> residents;

  static double distance(Point<double> a, Point<double> b) =>
      sqrt(pow(a.x - b.x, 2) + pow((a.y - b.y) * 1.25, 2));

  bool _clear(
    Point<double> point,
    CageResident resident, [
    double margin = 0,
  ]) => residents.every(
    (other) =>
        identical(other, resident) ||
        distance(point, other.position) >= separation + margin,
  );

  void faceFront() {
    for (final resident in residents) {
      resident.motion = CageMotion.front;
      resident.remaining = 1.5 + random.nextDouble() * 2.5;
    }
  }

  void _pick(CageResident resident) {
    for (var attempt = 0; attempt < 30; attempt++) {
      final point = Point(
        random.nextDouble() * 1.56 - .78,
        .08 + random.nextDouble() * .84,
      );
      if (_clear(point, resident, .1)) {
        resident.destination = point;
        resident.motion = CageMotion.walking;
        return;
      }
    }
    resident.motion = CageMotion.front;
    resident.remaining = 1.5 + random.nextDouble() * 2.5;
  }

  void advance(double seconds) {
    if (!seconds.isFinite || seconds <= 0) return;
    while (seconds > 0) {
      final dt = min(seconds, 1 / 60);
      seconds -= dt;
      for (final resident in residents) {
        resident.frameTime += dt;
        if (resident.motion != CageMotion.walking) {
          resident.remaining -= dt;
          if (resident.remaining <= 0) {
            if (resident.motion == CageMotion.front || random.nextBool()) {
              _pick(resident);
            } else {
              resident.motion = CageMotion.front;
              resident.remaining = 1.5 + random.nextDouble() * 2.5;
            }
          }
          continue;
        }
        final delta = resident.destination - resident.position;
        final length = delta.magnitude;
        final step = (.13 + .11 * resident.position.y) * dt;
        if (length < .02) {
          resident.motion = CageMotion.resting;
          resident.remaining = .8 + random.nextDouble() * 1.7;
          continue;
        }
        final next = resident.position + delta * (min(step, length) / length);
        if (!_clear(next, resident)) {
          // 待った後に必ず別の目的地を選び、同じ相手に向かい続けない。
          _pick(resident);
          resident.motion = CageMotion.resting;
          resident.remaining = .8 + random.nextDouble() * 1.7;
          continue;
        }
        resident.position = next;
        if (delta.x.abs() > .01) resident.facesLeft = delta.x < 0;
      }
    }
  }
}
