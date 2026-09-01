enum RunWeather {
  sunny('sunny', '晴れ', '☀️'),
  cloudy('cloudy', 'くもり', '🌤'),
  rainy('rainy', '雨', '☔'),
  snowy('snowy', '雪', '❄️');

  const RunWeather(this.id, this.label, this.icon);

  final String id;
  final String label;
  final String icon;

  static RunWeather? fromId(String? id) {
    if (id == null) {
      return null;
    }

    for (final weather in values) {
      if (weather.id == id) {
        return weather;
      }
    }

    return null;
  }
}
