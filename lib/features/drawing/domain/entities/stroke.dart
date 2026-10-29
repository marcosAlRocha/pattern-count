import 'dart:math' as math;

import 'image_size.dart';
import 'region.dart';
import 'shape_kind.dart';
import 'stroke_point.dart';

/// Um desenho do usuário. No traço livre, [points] é o caminho completo. Nas
/// formas, guarda só o ponto inicial e o atual: o canto de partida e o canto
/// oposto no retângulo; o centro e um ponto da borda no círculo.
class Stroke {
  Stroke(List<StrokePoint> points, {this.kind = ShapeKind.freehand})
    : assert(points.isNotEmpty, 'Um traço precisa de ao menos um ponto'),
      points = List.unmodifiable(points);

  final List<StrokePoint> points;
  final ShapeKind kind;

  Stroke withPoint(StrokePoint point) => switch (kind) {
    ShapeKind.freehand => Stroke([...points, point], kind: kind),
    ShapeKind.rectangle ||
    ShapeKind.circle => Stroke([points.first, point], kind: kind),
  };

  /// Desloca o desenho sem deixar que ele saia da imagem. Um desenho que já
  /// ultrapassa a borda pode continuar onde está, mas não avançar mais.
  Stroke translatedWithin(double dx, double dy, ImageSize image) {
    final box = boundingBox;
    final limitedDx = dx
        .clamp(math.min(-box.left, 0), math.max(image.width - box.right, 0))
        .toDouble();
    final limitedDy = dy
        .clamp(math.min(-box.top, 0), math.max(image.height - box.bottom, 0))
        .toDouble();
    if (limitedDx == 0 && limitedDy == 0) return this;
    return Stroke([
      for (final point in points)
        StrokePoint(point.x + limitedDx, point.y + limitedDy),
    ], kind: kind);
  }

  /// Raio do círculo: distância do centro ao último ponto.
  double get radius {
    final dx = points.last.x - points.first.x;
    final dy = points.last.y - points.first.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  Region get boundingBox => switch (kind) {
    ShapeKind.circle => Region(
      left: points.first.x - radius,
      top: points.first.y - radius,
      right: points.first.x + radius,
      bottom: points.first.y + radius,
    ),
    ShapeKind.freehand || ShapeKind.rectangle => _pointsBounds(),
  };

  Region _pointsBounds() {
    var left = points.first.x;
    var right = points.first.x;
    var top = points.first.y;
    var bottom = points.first.y;
    for (final point in points) {
      if (point.x < left) left = point.x;
      if (point.x > right) right = point.x;
      if (point.y < top) top = point.y;
      if (point.y > bottom) bottom = point.y;
    }
    return Region(left: left, top: top, right: right, bottom: bottom);
  }
}
