class StrokePoint {
  const StrokePoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is StrokePoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}
