import 'image_size.dart';

class Region {
  const Region({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  /// Recorta a região para dentro dos limites da imagem.
  Region clampedTo(ImageSize image) => Region(
    left: left.clamp(0, image.width).toDouble(),
    top: top.clamp(0, image.height).toDouble(),
    right: right.clamp(0, image.width).toDouble(),
    bottom: bottom.clamp(0, image.height).toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is Region &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);
}
