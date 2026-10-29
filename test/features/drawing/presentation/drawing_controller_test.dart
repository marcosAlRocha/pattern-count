import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/drawing/domain/entities/drawing_tool.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/region.dart';
import 'package:pattern_count/features/drawing/domain/entities/shape_kind.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';
import 'package:pattern_count/features/drawing/domain/entities/view_transform.dart';
import 'package:pattern_count/features/drawing/domain/repositories/image_selector.dart';
import 'package:pattern_count/features/drawing/presentation/drawing_controller.dart';

class FakeImageSelector implements ImageSelector {
  FakeImageSelector(this.path);

  final String? path;

  @override
  Future<String?> pickFromGallery() async => path;
}

class SequenceImageSelector implements ImageSelector {
  SequenceImageSelector(this.paths);

  final List<String> paths;

  @override
  Future<String?> pickFromGallery() async => paths.removeAt(0);
}

DrawingController buildController({String? path = '/tmp/foto.jpg'}) =>
    DrawingController(FakeImageSelector(path));

/// Desenha uma linha de (0,0) a (10,20) com a ferramenta atual.
void drawLine(DrawingController controller) {
  controller
    ..startStroke(const StrokePoint(0, 0))
    ..extendStroke(const StrokePoint(10, 20))
    ..endStroke();
}

/// Controller com imagem 100x100 e um retângulo (10,10)-(30,30) como modelo.
DrawingController withRectangle() {
  final controller = buildController()
    ..setImageSize(const ImageSize(100, 100))
    ..selectTool(DrawingTool.rectangle);
  controller
    ..startStroke(const StrokePoint(10, 10))
    ..extendStroke(const StrokePoint(30, 30))
    ..endStroke();
  return controller;
}

void main() {
  group('pickImage', () {
    test('guarda o caminho da imagem escolhida e notifica', () async {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.pickImage();

      expect(controller.imagePath, '/tmp/foto.jpg');
      expect(notified, 1);
    });

    test('mantém o estado quando o usuário cancela', () async {
      final controller = buildController(path: null);
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.pickImage();

      expect(controller.imagePath, isNull);
      expect(notified, 0);
    });

    test('descarta o modelo e o histórico ao trocar de imagem', () async {
      final controller = buildController();
      drawLine(controller);

      await controller.pickImage();
      controller.undo();

      expect(controller.pattern, isNull);
    });
  });

  group('tamanho da imagem', () {
    test('setImageSize guarda o tamanho e notifica uma única vez', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      controller
        ..setImageSize(const ImageSize(400, 300))
        ..setImageSize(const ImageSize(400, 300));

      expect(controller.imageSize, const ImageSize(400, 300));
      expect(notified, 1);
    });

    test('escolher o mesmo arquivo mantém o tamanho', () async {
      final controller = buildController();
      await controller.pickImage();
      controller.setImageSize(const ImageSize(10, 10));

      await controller.pickImage();

      expect(controller.imageSize, const ImageSize(10, 10));
    });

    test('escolher outro arquivo zera o tamanho', () async {
      final selector = SequenceImageSelector(['/tmp/a.jpg', '/tmp/b.jpg']);
      final controller = DrawingController(selector);
      await controller.pickImage();
      controller.setImageSize(const ImageSize(400, 300));

      await controller.pickImage();

      expect(controller.imageSize, isNull);
    });
  });

  group('zoom', () {
    test('setViewTransform guarda e notifica uma única vez', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      controller
        ..setViewTransform(const ViewTransform(zoom: 2))
        ..setViewTransform(const ViewTransform(zoom: 2));

      expect(controller.viewTransform.zoom, 2);
      expect(notified, 1);
    });

    test('zoomBy aproxima e afasta em torno do centro', () {
      final controller = buildController();

      controller.zoomBy(2, viewWidth: 400, viewHeight: 400);
      expect(controller.viewTransform.zoom, 2);

      controller.zoomBy(0.5, viewWidth: 400, viewHeight: 400);
      expect(controller.viewTransform, const ViewTransform());
    });

    test('resetViewTransform volta ao enquadramento original', () {
      final controller = buildController()
        ..zoomBy(3, viewWidth: 400, viewHeight: 400);

      controller.resetViewTransform();

      expect(controller.viewTransform, const ViewTransform());
    });

    test('escolher imagem volta ao enquadramento original', () async {
      final controller = buildController()
        ..zoomBy(3, viewWidth: 400, viewHeight: 400);

      await controller.pickImage();

      expect(controller.viewTransform, const ViewTransform());
    });
  });

  group('ferramentas', () {
    test('começa no traço livre e troca de ferramenta notificando', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);
      expect(controller.tool, DrawingTool.freehand);

      controller
        ..selectTool(DrawingTool.rectangle)
        ..selectTool(DrawingTool.rectangle);

      expect(controller.tool, DrawingTool.rectangle);
      expect(notified, 1);
    });

    test('o novo traço usa a forma da ferramenta selecionada', () {
      final controller = buildController()..selectTool(DrawingTool.circle);

      controller
        ..startStroke(const StrokePoint(50, 50))
        ..extendStroke(const StrokePoint(60, 50))
        ..endStroke();

      expect(controller.pattern!.kind, ShapeKind.circle);
      expect(controller.pattern!.radius, 10);
    });

    test('a ferramenta de mover não desenha', () {
      final controller = buildController()..selectTool(DrawingTool.move);

      controller
        ..startStroke(const StrokePoint(1, 1))
        ..extendStroke(const StrokePoint(2, 2))
        ..endStroke();

      expect(controller.pattern, isNull);
    });

    test('a região é recortada para dentro da imagem', () {
      final controller = buildController()
        ..setImageSize(const ImageSize(100, 100))
        ..selectTool(DrawingTool.circle);

      controller
        ..startStroke(const StrokePoint(10, 10))
        ..extendStroke(const StrokePoint(30, 10))
        ..endStroke();

      expect(
        controller.selectedRegion,
        const Region(left: 0, top: 0, right: 30, bottom: 30),
      );
    });
  });

  group('modelo único', () {
    test('um traço completo vira o modelo', () {
      final controller = buildController();

      drawLine(controller);

      expect(controller.pattern!.points, hasLength(2));
      expect(
        controller.selectedRegion,
        const Region(left: 0, top: 0, right: 10, bottom: 20),
      );
    });

    test('sem desenho não há modelo nem região', () {
      final controller = buildController();

      expect(controller.pattern, isNull);
      expect(controller.selectedRegion, isNull);
    });

    test('o traço em andamento aparece como modelo', () {
      final controller = buildController()
        ..startStroke(const StrokePoint(1, 1))
        ..extendStroke(const StrokePoint(2, 2));

      expect(controller.pattern!.points, hasLength(2));
    });

    test('um novo desenho substitui o modelo anterior', () {
      final controller = withRectangle();
      controller.selectTool(DrawingTool.circle);

      controller
        ..startStroke(const StrokePoint(50, 50))
        ..extendStroke(const StrokePoint(55, 50))
        ..endStroke();

      expect(controller.pattern!.kind, ShapeKind.circle);
    });

    test('extendStroke e endStroke sem traço iniciado são ignorados', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      controller
        ..extendStroke(const StrokePoint(1, 1))
        ..endStroke();

      expect(controller.pattern, isNull);
      expect(notified, 0);
    });

    test('cancelar o traço em andamento mantém o modelo anterior', () {
      final controller = withRectangle();
      controller
        ..startStroke(const StrokePoint(60, 60))
        ..extendStroke(const StrokePoint(70, 70));
      expect(controller.pattern!.points.first, const StrokePoint(60, 60));

      controller
        ..cancelStroke()
        ..endStroke();

      expect(controller.pattern!.points.first, const StrokePoint(10, 10));
    });

    test('cancelStroke sem traço em andamento não notifica', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      controller.cancelStroke();

      expect(notified, 0);
    });
  });

  group('mover', () {
    test('desloca o modelo e a região acompanha', () {
      final controller = withRectangle();

      controller
        ..beginMove()
        ..moveBy(5, 8)
        ..endMove();

      expect(
        controller.selectedRegion,
        const Region(left: 15, top: 18, right: 35, bottom: 38),
      );
    });

    test('não deixa o modelo sair da imagem', () {
      final controller = withRectangle();

      controller
        ..beginMove()
        ..moveBy(-500, 500)
        ..endMove();

      expect(
        controller.selectedRegion,
        const Region(left: 0, top: 80, right: 20, bottom: 100),
      );
    });

    test('sem modelo ou sem tamanho da imagem, mover não faz nada', () {
      final noModel = buildController()..setImageSize(const ImageSize(10, 10));
      var notified = 0;
      noModel.addListener(() => notified++);
      noModel
        ..beginMove()
        ..moveBy(1, 1)
        ..endMove();
      expect(noModel.pattern, isNull);
      expect(notified, 0);

      final noSize = buildController();
      drawLine(noSize);
      noSize
        ..beginMove()
        ..moveBy(1, 1)
        ..endMove();
      expect(noSize.selectedRegion!.left, 0);
    });

    test('mover contra a borda, sem efeito, não notifica', () {
      final controller = withRectangle();
      controller
        ..beginMove()
        ..moveBy(-10, -10);
      var notified = 0;
      controller.addListener(() => notified++);

      controller
        ..moveBy(-5, -5)
        ..endMove();

      expect(notified, 0);
    });

    test('um movimento inteiro é um único passo no desfazer', () {
      final controller = withRectangle();

      controller
        ..beginMove()
        ..moveBy(5, 0)
        ..moveBy(5, 0)
        ..moveBy(0, 7)
        ..endMove();
      controller.undo();

      expect(
        controller.selectedRegion,
        const Region(left: 10, top: 10, right: 30, bottom: 30),
      );
    });

    test('movimento sem deslocamento real não entra no histórico', () {
      final controller = withRectangle();
      controller
        ..beginMove()
        ..endMove();

      controller.undo();

      expect(controller.pattern, isNull);
    });
  });

  group('undo e clear', () {
    test('undo desfaz o desenho e volta a não ter modelo', () {
      final controller = buildController();
      drawLine(controller);

      controller.undo();

      expect(controller.pattern, isNull);
    });

    test('undo volta ao modelo anterior quando ele foi substituído', () {
      final controller = withRectangle();
      controller.selectTool(DrawingTool.circle);
      controller
        ..startStroke(const StrokePoint(50, 50))
        ..extendStroke(const StrokePoint(55, 50))
        ..endStroke();

      controller.undo();

      expect(controller.pattern!.kind, ShapeKind.rectangle);
    });

    test('undo sem histórico não notifica', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      controller.undo();

      expect(notified, 0);
    });

    test('clear remove o modelo e pode ser desfeito', () {
      final controller = withRectangle();

      controller.clear();
      expect(controller.pattern, isNull);

      controller.undo();
      expect(controller.pattern!.kind, ShapeKind.rectangle);
    });

    test('clear remove também o traço em andamento', () {
      final controller = buildController()
        ..startStroke(const StrokePoint(5, 5));

      controller.clear();
      controller.endStroke();

      expect(controller.pattern, isNull);
    });

    test('clear sem nada desenhado não notifica', () {
      final controller = buildController();
      var notified = 0;
      controller.addListener(() => notified++);

      controller.clear();

      expect(notified, 0);
    });
  });
}
