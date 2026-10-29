import 'dart:math' as math;

import 'image_size.dart';
import 'stroke_point.dart';
import 'view_transform.dart';

/// Converte pontos entre a área de exibição e os pixels da imagem quando a
/// imagem é exibida inteira e centralizada (equivalente a `BoxFit.contain`),
/// com zoom e deslocamento opcionais.
class ContainMapping {
  ContainMapping({
    required this.image,
    required this.viewWidth,
    required this.viewHeight,
    this.transform = const ViewTransform(),
  }) : assert(viewWidth > 0 && viewHeight > 0, 'A área de exibição é vazia'),
       scale =
           math.min(viewWidth / image.width, viewHeight / image.height) *
           transform.zoom {
    offsetX =
        (viewWidth * transform.zoom - image.width * scale) / 2 + transform.panX;
    offsetY =
        (viewHeight * transform.zoom - image.height * scale) / 2 +
        transform.panY;
  }

  final ImageSize image;
  final double viewWidth;
  final double viewHeight;
  final ViewTransform transform;

  /// Quantos pixels de tela correspondem a um pixel da imagem.
  final double scale;
  late final double offsetX;
  late final double offsetY;

  /// Pontos fora da imagem (nas faixas vazias) são levados para a borda.
  StrokePoint toImagePoint(StrokePoint point) => StrokePoint(
    ((point.x - offsetX) / scale).clamp(0, image.width).toDouble(),
    ((point.y - offsetY) / scale).clamp(0, image.height).toDouble(),
  );

  StrokePoint toViewPoint(StrokePoint point) =>
      StrokePoint(point.x * scale + offsetX, point.y * scale + offsetY);
}
