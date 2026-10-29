import 'package:flutter/foundation.dart';

import '../domain/entities/drawing_tool.dart';
import '../domain/entities/image_size.dart';
import '../domain/entities/region.dart';
import '../domain/entities/stroke.dart';
import '../domain/entities/stroke_point.dart';
import '../domain/entities/view_transform.dart';
import '../domain/repositories/image_selector.dart';

/// Controla o modelo de padrão: um único desenho sobre a imagem, que pode ser
/// refeito, movido, desfeito e limpo.
class DrawingController extends ChangeNotifier {
  DrawingController(this._imageSelector);

  final ImageSelector _imageSelector;

  /// Estados anteriores do modelo (`null` = sem modelo), do mais antigo ao mais
  /// recente, usados pelo desfazer.
  final List<Stroke?> _history = [];
  Stroke? _committed;
  Stroke? _current;
  Stroke? _moveStart;
  String? _imagePath;
  ImageSize? _imageSize;
  DrawingTool _tool = DrawingTool.freehand;
  ViewTransform _viewTransform = const ViewTransform();

  String? get imagePath => _imagePath;

  /// Tamanho em pixels da imagem exibida; `null` até ela ser carregada.
  ImageSize? get imageSize => _imageSize;

  /// O modelo de padrão: o traço em andamento, se houver, senão o confirmado.
  Stroke? get pattern => _current ?? _committed;

  /// Região do modelo, em pixels da imagem e recortada aos limites dela.
  Region? get selectedRegion {
    final box = pattern?.boundingBox;
    if (box == null) return null;
    final size = _imageSize;
    return size == null ? box : box.clampedTo(size);
  }

  DrawingTool get tool => _tool;

  void selectTool(DrawingTool tool) {
    if (tool == _tool) return;
    _tool = tool;
    notifyListeners();
  }

  ViewTransform get viewTransform => _viewTransform;

  void setViewTransform(ViewTransform transform) {
    if (transform == _viewTransform) return;
    _viewTransform = transform;
    notifyListeners();
  }

  /// Aproxima ([factor] > 1) ou afasta ([factor] < 1) em torno do centro.
  void zoomBy(
    double factor, {
    required double viewWidth,
    required double viewHeight,
  }) => setViewTransform(
    _viewTransform.zoomAt(
      focalX: viewWidth / 2,
      focalY: viewHeight / 2,
      newZoom: _viewTransform.zoom * factor,
      viewWidth: viewWidth,
      viewHeight: viewHeight,
    ),
  );

  void resetViewTransform() => setViewTransform(const ViewTransform());

  Future<void> pickImage() async {
    final path = await _imageSelector.pickFromGallery();
    if (path == null) return;
    if (path != _imagePath) _imageSize = null;
    _imagePath = path;
    _viewTransform = const ViewTransform();
    _history.clear();
    _committed = null;
    _current = null;
    _moveStart = null;
    notifyListeners();
  }

  void setImageSize(ImageSize size) {
    if (size == _imageSize) return;
    _imageSize = size;
    notifyListeners();
  }

  /// Começa um novo desenho com a ferramenta atual. Os pontos são sempre em
  /// pixels da imagem. A ferramenta de mover não desenha.
  void startStroke(StrokePoint point) {
    final shape = _tool.shape;
    if (shape == null) return;
    _current = Stroke([point], kind: shape);
    notifyListeners();
  }

  void extendStroke(StrokePoint point) {
    final current = _current;
    if (current == null) return;
    _current = current.withPoint(point);
    notifyListeners();
  }

  /// Confirma o desenho em andamento, que substitui o modelo anterior.
  void endStroke() {
    final current = _current;
    if (current == null) return;
    _history.add(_committed);
    _committed = current;
    _current = null;
    notifyListeners();
  }

  /// Descarta o traço em andamento, por exemplo quando o gesto vira um zoom.
  /// O modelo anterior continua valendo.
  void cancelStroke() {
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }

  /// Marca o início de um movimento, para que ele conte como um único passo
  /// no desfazer.
  void beginMove() {
    _moveStart = _committed;
  }

  /// Desloca o modelo em pixels da imagem, sem sair dela.
  void moveBy(double dx, double dy) {
    final model = _committed;
    final size = _imageSize;
    if (model == null || size == null) return;
    final moved = model.translatedWithin(dx, dy, size);
    if (identical(moved, model)) return;
    _committed = moved;
    notifyListeners();
  }

  void endMove() {
    final start = _moveStart;
    _moveStart = null;
    if (start != null && !identical(start, _committed)) {
      _history.add(start);
    }
  }

  void undo() {
    if (_history.isEmpty) return;
    _committed = _history.removeLast();
    _current = null;
    notifyListeners();
  }

  void clear() {
    if (_committed == null && _current == null) return;
    if (_committed != null) _history.add(_committed);
    _committed = null;
    _current = null;
    notifyListeners();
  }
}
