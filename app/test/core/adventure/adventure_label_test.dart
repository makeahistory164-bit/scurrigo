import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/adventure/adventure_label.dart';

void main() {
  group('AdventureLabel', () {
    test('距離境界ごとの冒険文言を返す', () {
      expect(AdventureLabel.forDistance(0), AdventureLabel.firstSteps);
      expect(AdventureLabel.forDistance(999.9), AdventureLabel.firstSteps);
      expect(AdventureLabel.forDistance(1000), AdventureLabel.oneKm);
      expect(AdventureLabel.forDistance(3000), AdventureLabel.threeKm);
      expect(AdventureLabel.forDistance(5000), AdventureLabel.fiveKm);
      expect(AdventureLabel.forDistance(10000), AdventureLabel.tenKm);
      expect(AdventureLabel.forDistance(21097.4), AdventureLabel.tenKm);
      expect(AdventureLabel.forDistance(21097.5), AdventureLabel.halfMarathon);
      expect(AdventureLabel.forDistance(42195), AdventureLabel.fullMarathon);
    });
  });
}
