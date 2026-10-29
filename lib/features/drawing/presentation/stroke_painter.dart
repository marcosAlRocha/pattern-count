import 'package:flutter/material.dart';

import '../domain/entities/contain_mapping.dart';
import '../domain/entities/image_size.dart';
import '../domain/entities/region.dart';
import '../domain/entities/shape_kind.dart';
import '../domain/entities/stroke.dart';
import '../domain/entities/stroke_point.dart';
import '../domain/entities/view_transform.dart';

class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.pattern,
    required this.imageSize,
    this.transform = const ViewTransform(),
    this.highlighted = false,
    this.matches = const [],
    this.roundMatches = false,
  });

  /// Padrões encontrados na contagem, em pixels da imagem.
  final List<Region> matches;
  final bool roundMatches;

  /// O modelo de padrão, em pixels da imagem.
  final Stroke? pattern;
  final ImageSize imageSize;
  final ViewTransform transform;

  /// Destaca o desenho quando ele está pronto para ser movido.
  final bool highlighted;

  @override
  void paint(Canvas canvas, Size size) {
    final mapping = ContainMapping(
      image: imageSize,
      viewWidth: size.width,
      viewHeight: size.height,
      transform: transform,
    );
    _paintMatches(canvas, mapping);

    final stroke = pattern;
    if (stroke == null) return;
    final paint = Paint()
      ..color = highlighted ? Colors.amber : Colors.redAccent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final first = mapping.toViewPoint(stroke.points.first);
    final last = mapping.toViewPoint(stroke.points.last);
    switch (stroke.kind) {
      case ShapeKind.freehand:
        final path = Path()..moveTo(first.x, first.y);
        for (final point in stroke.points.skip(1)) {
          final viewPoint = mapping.toViewPoint(point);
          path.lineTo(viewPoint.x, viewPoint.y);
        }
        canvas.drawPath(path, paint);
      case ShapeKind.rectangle:
        canvas.drawRect(
          Rect.fromPoints(Offset(first.x, first.y), Offset(last.x, last.y)),
          paint,
        );
      case ShapeKind.circle:
        canvas.drawCircle(
          Offset(first.x, first.y),
          stroke.radius * mapping.scale,
          paint,
        );
    }
  }

  void _paintMatches(Canvas canvas, ContainMapping mapping) {
    final paint = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (final match in matches) {
      final topLeft = mapping.toViewPoint(StrokePoint(match.left, match.top));
      final bottomRight = mapping.toViewPoint(
        StrokePoint(match.right, match.bottom),
      );
      final rect = Rect.fromPoints(
        Offset(topLeft.x, topLeft.y),
        Offset(bottomRight.x, bottomRight.y),
      );
      roundMatches
          ? canvas.drawOval(rect, paint)
          : canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(StrokePainter oldDelegate) => true;
}
