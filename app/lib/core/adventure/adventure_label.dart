class AdventureLabel {
  static const String firstSteps = '小さな一歩';
  static const String oneKm = '近所のお散歩';
  static const String threeKm = 'ひまわりの種を探しに行く';
  static const String fiveKm = '森まで大冒険';
  static const String tenKm = '隣町まで遠征';
  static const String halfMarathon = '大遠征';
  static const String fullMarathon = '伝説級の冒険';

  static String forDistance(double meters) {
    if (meters >= 42195) {
      return fullMarathon;
    }
    if (meters >= 21097.5) {
      return halfMarathon;
    }
    if (meters >= 10000) {
      return tenKm;
    }
    if (meters >= 5000) {
      return fiveKm;
    }
    if (meters >= 3000) {
      return threeKm;
    }
    if (meters >= 1000) {
      return oneKm;
    }
    return firstSteps;
  }
}
