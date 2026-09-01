import 'geo_point.dart';

class PolylineCodec {
  static const String _segmentSeparator = '\n';

  static String encode(List<GeoPoint> points, {int precision = 5}) {
    var lastLat = 0;
    var lastLng = 0;
    final factor = _pow10(precision);
    final buffer = StringBuffer();

    for (final point in points) {
      final lat = (point.latitude * factor).round();
      final lng = (point.longitude * factor).round();
      _encodeValue(lat - lastLat, buffer);
      _encodeValue(lng - lastLng, buffer);
      lastLat = lat;
      lastLng = lng;
    }

    return buffer.toString();
  }

  static String encodeSegments(
    List<List<GeoPoint>> segments, {
    int precision = 5,
  }) {
    return segments
        .where((segment) => segment.isNotEmpty)
        .map((segment) => encode(segment, precision: precision))
        .join(_segmentSeparator);
  }

  static List<List<GeoPoint>> decodeSegments(
    String encoded, {
    int precision = 5,
  }) {
    if (encoded.isEmpty) {
      return const [];
    }

    return encoded
        .split(_segmentSeparator)
        .where((segment) => segment.isNotEmpty)
        .map((segment) => decode(segment, precision: precision))
        .toList(growable: false);
  }

  static List<GeoPoint> decode(String encoded, {int precision = 5}) {
    final factor = _pow10(precision);
    final points = <GeoPoint>[];
    var index = 0;
    var lat = 0;
    var lng = 0;

    while (index < encoded.length) {
      final latResult = _decodeValue(encoded, index);
      index = latResult.nextIndex;
      final lngResult = _decodeValue(encoded, index);
      index = lngResult.nextIndex;
      lat += latResult.value;
      lng += lngResult.value;
      points.add(GeoPoint(latitude: lat / factor, longitude: lng / factor));
    }

    return points;
  }

  static void _encodeValue(int value, StringBuffer buffer) {
    var shifted = value < 0 ? ~(value << 1) : value << 1;
    while (shifted >= 0x20) {
      buffer.writeCharCode((0x20 | (shifted & 0x1f)) + 63);
      shifted >>= 5;
    }
    buffer.writeCharCode(shifted + 63);
  }

  static _DecodeResult _decodeValue(String encoded, int startIndex) {
    var result = 0;
    var shift = 0;
    var index = startIndex;
    int byte;

    do {
      byte = encoded.codeUnitAt(index++) - 63;
      result |= (byte & 0x1f) << shift;
      shift += 5;
    } while (byte >= 0x20 && index <= encoded.length);

    final value = (result & 1) == 1 ? ~(result >> 1) : result >> 1;
    return _DecodeResult(value: value, nextIndex: index);
  }

  static int _pow10(int precision) {
    var factor = 1;
    for (var i = 0; i < precision; i++) {
      factor *= 10;
    }
    return factor;
  }
}

class _DecodeResult {
  const _DecodeResult({required this.value, required this.nextIndex});

  final int value;
  final int nextIndex;
}
