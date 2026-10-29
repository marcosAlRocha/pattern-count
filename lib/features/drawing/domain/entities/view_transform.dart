/// Zoom e deslocamento aplicados à imagem já enquadrada na área de exibição.
/// Um ponto `p` da área (imagem inteira, zoom 1) vai para `p * zoom + pan`.
class ViewTransform {
  const ViewTransform({this.zoom = 1, this.panX = 0, this.panY = 0});

  static const double minZoom = 1;
  static const double maxZoom = 8;

  final double zoom;
  final double panX;
  final double panY;

  /// Muda o zoom mantendo fixo, na tela, o ponto sob ([focalX], [focalY]).
  ViewTransform zoomAt({
    required double focalX,
    required double focalY,
    required double newZoom,
    required double viewWidth,
    required double viewHeight,
  }) {
    final target = newZoom.clamp(minZoom, maxZoom).toDouble();
    final ratio = target / zoom;
    return ViewTransform(
      zoom: target,
      panX: focalX - (focalX - panX) * ratio,
      panY: focalY - (focalY - panY) * ratio,
    )._clamped(viewWidth, viewHeight);
  }

  ViewTransform panBy({
    required double dx,
    required double dy,
    required double viewWidth,
    required double viewHeight,
  }) => ViewTransform(
    zoom: zoom,
    panX: panX + dx,
    panY: panY + dy,
  )._clamped(viewWidth, viewHeight);

  /// Impede que a área ampliada deixe de cobrir a área de exibição.
  ViewTransform _clamped(double viewWidth, double viewHeight) => ViewTransform(
    zoom: zoom,
    panX: panX.clamp(viewWidth * (1 - zoom), 0).toDouble(),
    panY: panY.clamp(viewHeight * (1 - zoom), 0).toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is ViewTransform &&
      other.zoom == zoom &&
      other.panX == panX &&
      other.panY == panY;

  @override
  int get hashCode => Object.hash(zoom, panX, panY);
}
