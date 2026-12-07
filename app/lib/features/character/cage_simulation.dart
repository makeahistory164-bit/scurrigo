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
  CageSimulation({
    required int count,
    required this.random,
    this._selectedIndex = 0,
  }) : residents = [] {
    for (var i = 0; i < count; i++) {
      residents.add(CageResident(const Point(0, 0)));
    }
    arrangeStill();
  }

  int _selectedIndex;

  bool _near(int index) => residents.length == 1 || index == _selectedIndex;

  void select(int index, {bool still = false}) {
    if (_selectedIndex == index) return;
    _selectedIndex = index;
    if (still) {
      arrangeStill();
    } else {
      for (final resident in residents) {
        _pick(resident);
      }
    }
  }

  /// 奥の仲間は左右へ分散し、動きを減らす設定でも距離を保つ。
  void arrangeStill() {
    final back = [
      for (var i = 0; i < residents.length; i++)
        if (!_near(i)) i,
    ];
    for (var i = 0; i < residents.length; i++) {
      final slot = back.indexOf(i);
      final x = _near(i) || back.length == 1
          ? 0.0
          : -.75 + 1.5 * slot / (back.length - 1);
      final resident = residents[i];
      resident.position = Point(x, _near(i) ? .86 : .18);
      resident.destination = resident.position;
      resident.motion = CageMotion.front;
      resident.facesLeft = false;
      resident.remaining = .3 + random.nextDouble() * .7;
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
    final near = _near(residents.indexOf(resident));
    var best = resident.position;
    var bestClearance = -1.0;
    for (var attempt = 0; attempt < 200; attempt++) {
      final point = Point(
        random.nextDouble() * 1.56 - .78,
        (near ? .55 : .08) + random.nextDouble() * .37,
      );
      final clearance = residents
          .where((other) => !identical(other, resident))
          .fold<double>(
            double.infinity,
            (value, other) => min(value, distance(point, other.position)),
          );
      if (clearance > bestClearance) {
        best = point;
        bestClearance = clearance;
      }
      if (_clear(point, resident, .02)) {
        resident.destination = point;
        resident.motion = CageMotion.walking;
        return;
      }
    }
    // 到着先が一時的に埋まっていても歩き始め、実際の一歩で距離を守る。
    resident.destination = best;
    resident.motion = CageMotion.walking;
    resident.remaining = 0;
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
        final near = _near(residents.indexOf(resident));
        final inHomeRange =
            resident.position.y >= (near ? .55 : .08) &&
            resident.position.y <= (near ? .92 : .45);
        if (length < .02 && inHomeRange) {
          resident.motion = CageMotion.resting;
          resident.remaining = .8 + random.nextDouble() * 1.7;
          continue;
        }
        var next = resident.position + delta * (min(step, length) / length);
        if (!_clear(next, resident)) {
          // 接触面に沿って回り込む。左右の候補を決まった順に試し、
          // お互いに正面で待ち続ける状態を作らない。
          final angle = atan2(delta.y, delta.x);
          Point<double>? detour;
          for (final turn in [.4, -.4, .8, -.8, 1.2, -1.2, 1.6, -1.6]) {
            final candidate =
                resident.position +
                Point(cos(angle + turn), sin(angle + turn)) * step;
            final near = _near(residents.indexOf(resident));
            final inRange =
                resident.position.y >= (near ? .55 : .08) &&
                resident.position.y <= (near ? .92 : .45);
            if (candidate.x.abs() <= .78 &&
                candidate.y >= (inRange && near ? .55 : .08) &&
                candidate.y <= (inRange && !near ? .45 : .92) &&
                _clear(candidate, resident)) {
              detour = candidate;
              break;
            }
          }
          if (detour == null) {
            _pick(resident);
            resident.remaining = .2;
            continue;
          }
          next = detour;
          // 迂回中も目的地を更新して同じ接触面への往復を避ける。
          resident.remaining += dt;
          if (resident.remaining > .6) {
            _pick(resident);
            resident.remaining = 0;
          }
        } else {
          resident.remaining = 0;
        }
        resident.position = next;
        if (delta.x.abs() > .01) resident.facesLeft = delta.x < 0;
      }
    }
  }
}
