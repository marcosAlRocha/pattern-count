import 'package:flutter/material.dart';

import '../domain/entities/contain_mapping.dart';
import '../domain/entities/drawing_tool.dart';
import '../domain/entities/image_size.dart';
import '../domain/entities/region.dart';
import '../domain/entities/stroke_point.dart';
import '../domain/entities/view_transform.dart';
import 'drawing_controller.dart';
import 'stroke_painter.dart';

/// Exibe a imagem e recebe os traços, convertendo os toques para pixels da
/// imagem. Um dedo desenha; dois dedos fazem zoom e deslocamento. Também
/// informa ao controller o tamanho real da imagem exibida.
class DrawingSurface extends StatefulWidget {
  const DrawingSurface({
    super.key,
    required this.controller,
    required this.imageProvider,
    this.matches = const [],
    this.roundMatches = false,
  });

  final DrawingController controller;
  final ImageProvider imageProvider;

  /// Padrões encontrados, em pixels da imagem, desenhados sobre ela.
  final List<Region> matches;

  /// Desenha os achados como elipses (modelo circular) em vez de retângulos.
  final bool roundMatches;

  @override
  State<DrawingSurface> createState() => _DrawingSurfaceState();
}

class _DrawingSurfaceState extends State<DrawingSurface> {
  static const double _buttonZoomFactor = 1.5;

  late final ImageStreamListener _listener = ImageStreamListener(
    _onImage,
    onError: (_, _) {},
  );
  ImageStream? _stream;

  // Estado do gesto em andamento.
  int _pointerCount = 0;
  bool _drawing = false;
  bool _moving = false;
  // Depois que um segundo dedo toca, o gesto vira zoom até todos saírem.
  bool _multiTouch = false;
  ViewTransform _baseTransform = const ViewTransform();
  Offset _baseFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(DrawingSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageProvider != widget.imageProvider) _resolve();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  void _resolve() {
    _stream?.removeListener(_listener);
    _stream = widget.imageProvider.resolve(ImageConfiguration.empty)
      ..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool synchronousCall) {
    final size = ImageSize(
      info.image.width.toDouble(),
      info.image.height.toDouble(),
    );
    // Evita notificar o controller no meio de uma construção de widgets.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.setImageSize(size);
    });
  }

  void _rebase(Offset focal) {
    _baseTransform = widget.controller.viewTransform;
    _baseFocal = focal;
  }

  void _enterMultiTouch() {
    _multiTouch = true;
    if (_drawing) {
      widget.controller.cancelStroke();
      _drawing = false;
    }
    _finishMove();
  }

  void _finishMove() {
    if (!_moving) return;
    widget.controller.endMove();
    _moving = false;
  }

  void _onScaleStart(ScaleStartDetails d, ContainMapping? mapping) {
    _pointerCount = d.pointerCount;
    _rebase(d.localFocalPoint);
    if (_pointerCount >= 2) _enterMultiTouch();
    if (_pointerCount != 1 || _multiTouch || mapping == null) return;

    final controller = widget.controller;
    if (controller.tool == DrawingTool.move) {
      // Com um único modelo, arrastar em qualquer ponto o move, e o dedo não
      // cobre a forma enquanto ela é posicionada.
      if (controller.pattern == null) return;
      _moving = true;
      controller.beginMove();
    } else {
      _drawing = true;
      controller.startStroke(
        mapping.toImagePoint(
          StrokePoint(d.localFocalPoint.dx, d.localFocalPoint.dy),
        ),
      );
    }
  }

  void _onScaleUpdate(
    ScaleUpdateDetails d,
    ContainMapping? mapping,
    Size viewSize,
  ) {
    if (d.pointerCount != _pointerCount) {
      _pointerCount = d.pointerCount;
      _rebase(d.localFocalPoint);
    }
    if (_pointerCount >= 2) {
      _enterMultiTouch();
      final transform = _baseTransform
          .zoomAt(
            focalX: _baseFocal.dx,
            focalY: _baseFocal.dy,
            newZoom: _baseTransform.zoom * d.scale,
            viewWidth: viewSize.width,
            viewHeight: viewSize.height,
          )
          .panBy(
            dx: d.localFocalPoint.dx - _baseFocal.dx,
            dy: d.localFocalPoint.dy - _baseFocal.dy,
            viewWidth: viewSize.width,
            viewHeight: viewSize.height,
          );
      widget.controller.setViewTransform(transform);
    } else if (_moving && mapping != null) {
      widget.controller.moveBy(
        d.focalPointDelta.dx / mapping.scale,
        d.focalPointDelta.dy / mapping.scale,
      );
    } else if (_drawing && mapping != null) {
      widget.controller.extendStroke(
        mapping.toImagePoint(
          StrokePoint(d.localFocalPoint.dx, d.localFocalPoint.dy),
        ),
      );
    }
  }

  void _onScaleEnd(ScaleEndDetails d) {
    _pointerCount = d.pointerCount;
    if (d.pointerCount >= 2) _enterMultiTouch();
    if (d.pointerCount == 0) {
      if (_drawing) widget.controller.endStroke();
      _drawing = false;
      _finishMove();
      _multiTouch = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final imageSize = controller.imageSize;
    final transform = controller.viewTransform;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewSize = constraints.biggest;
        final mapping =
            imageSize == null || viewSize.width <= 0 || viewSize.height <= 0
            ? null
            : ContainMapping(
                image: imageSize,
                viewWidth: viewSize.width,
                viewHeight: viewSize.height,
                transform: transform,
              );

        return Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                child: GestureDetector(
                  key: const Key('drawing-surface'),
                  onScaleStart: (d) => _onScaleStart(d, mapping),
                  onScaleUpdate: (d) => _onScaleUpdate(d, mapping, viewSize),
                  onScaleEnd: _onScaleEnd,
                  child: CustomPaint(
                    foregroundPainter: imageSize == null
                        ? null
                        : StrokePainter(
                            pattern: controller.pattern,
                            matches: widget.matches,
                            roundMatches: widget.roundMatches,
                            imageSize: imageSize,
                            transform: transform,
                            highlighted: controller.tool == DrawingTool.move,
                          ),
                    child: SizedBox.expand(
                      child: Transform(
                        transform: Matrix4.identity()
                          ..translateByDouble(
                            transform.panX,
                            transform.panY,
                            0,
                            1,
                          )
                          ..scaleByDouble(transform.zoom, transform.zoom, 1, 1),
                        child: Image(
                          image: widget.imageProvider,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) => const Center(
                            child: Text('Não foi possível abrir a imagem'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Column(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Aproximar',
                    icon: const Icon(Icons.zoom_in),
                    onPressed: () => controller.zoomBy(
                      _buttonZoomFactor,
                      viewWidth: viewSize.width,
                      viewHeight: viewSize.height,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Afastar',
                    icon: const Icon(Icons.zoom_out),
                    onPressed: () => controller.zoomBy(
                      1 / _buttonZoomFactor,
                      viewWidth: viewSize.width,
                      viewHeight: viewSize.height,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Ajustar à tela',
                    icon: const Icon(Icons.fit_screen),
                    onPressed: controller.resetViewTransform,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
