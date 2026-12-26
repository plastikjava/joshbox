import 'dart:math';

/// The way of the balloons: corners are rounded and points are spaced evenly.
class GangTrack {
  static const double _step = 0.1;
  static const double _corner = 1.0;

  final List<Point<double>> points = [];

  GangTrack(List<Point<double>> corners) {
    final line = <Point<double>>[corners.first];
    for (var i = 1; i < corners.length - 1; i++) {
      final a = corners[i - 1], b = corners[i], c = corners[i + 1];
      final cutA = min(_corner, a.distanceTo(b) / 2), cutC = min(_corner, b.distanceTo(c) / 2);
      final from = _lerp(b, a, cutA / a.distanceTo(b)), to = _lerp(b, c, cutC / b.distanceTo(c));
      for (var k = 0; k <= 8; k++) {
        line.add(_lerp(_lerp(from, b, k / 8), _lerp(b, to, k / 8), k / 8));
      }
    }
    line.add(corners.last);

    var rest = 0.0;
    for (var i = 1; i < line.length; i++) {
      final length = line[i - 1].distanceTo(line[i]);
      if (length == 0) continue;
      while (rest <= length) {
        points.add(_lerp(line[i - 1], line[i], rest / length));
        rest += _step;
      }
      rest -= length;
    }
    points.add(corners.last);
  }

  static Point<double> _lerp(Point<double> a, Point<double> b, double t) => a + (b - a) * t;

  double get length => (points.length - 1) * _step;
  Point<double> get end => points.last;

  Point<double> at(double distance) {
    final f = (distance / _step).clamp(0.0, points.length - 1.0);
    final i = min(f.floor(), points.length - 2);
    return _lerp(points[i], points[i + 1], f - i);
  }

  double distanceTo(Point<double> p) => points.map(p.distanceTo).reduce(min);
}
