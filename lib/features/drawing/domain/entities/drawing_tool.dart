import 'shape_kind.dart';

enum DrawingTool {
  freehand(ShapeKind.freehand),
  rectangle(ShapeKind.rectangle),
  circle(ShapeKind.circle),
  move(null);

  const DrawingTool(this.shape);

  /// Forma criada pela ferramenta; `null` quando ela não desenha.
  final ShapeKind? shape;
}
