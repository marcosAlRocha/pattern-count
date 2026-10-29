import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/drawing/domain/entities/contain_mapping.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';
import 'package:pattern_count/features/drawing/domain/entities/view_transform.dart';

void main() {
  const view = 400.0;

  group('ViewTransform', () {
    test('começa sem zoom e sem deslocamento', () {
      const t = ViewTransform();

      expect(t.zoom, 1);
      expect(t.panX, 0);
      expect(t.panY, 0);
    });

    test('zoomAt mantém fixo o ponto sob o foco', () {
      final mapping1 = ContainMapping(
        image: const ImageSize(800, 600),
        viewWidth: view,
        viewHeight: view,
      );
      const focal = StrokePoint(300, 120);
      final imageBefore = mapping1.toImagePoint(focal);

      final zoomed = const ViewTransform().zoomAt(
        focalX: focal.x,
        focalY: focal.y,
        newZoom: 3,
        viewWidth: view,
        viewHeight: view,
      );
      final mapping2 = ContainMapping(
        image: const ImageSize(800, 600),
        viewWidth: view,
        viewHeight: view,
        transform: zoomed,
      );

      final imageAfter = mapping2.toImagePoint(focal);
      expect(imageAfter.x, closeTo(imageBefore.x, 1e-9));
      expect(imageAfter.y, closeTo(imageBefore.y, 1e-9));
      expect(zoomed.zoom, 3);
    });

    test('zoom é limitado entre o mínimo e o máximo', () {
      final tooMuch = const ViewTransform().zoomAt(
        focalX: 0,
        focalY: 0,
        newZoom: 100,
        viewWidth: view,
        viewHeight: view,
      );
      final tooLittle = tooMuch.zoomAt(
        focalX: 0,
        focalY: 0,
        newZoom: 0.1,
        viewWidth: view,
        viewHeight: view,
      );

      expect(tooMuch.zoom, ViewTransform.maxZoom);
      expect(tooLittle.zoom, ViewTransform.minZoom);
    });

    test('voltar ao zoom mínimo zera o deslocamento', () {
      final zoomed = const ViewTransform().zoomAt(
        focalX: 350,
        focalY: 350,
        newZoom: 4,
        viewWidth: view,
        viewHeight: view,
      );

      final back = zoomed.zoomAt(
        focalX: 10,
        focalY: 10,
        newZoom: 1,
        viewWidth: view,
        viewHeight: view,
      );

      expect(back, const ViewTransform());
    });

    test('panBy não deixa a imagem sair da área de exibição', () {
      final zoomed = const ViewTransform().zoomAt(
        focalX: 0,
        focalY: 0,
        newZoom: 2,
        viewWidth: view,
        viewHeight: view,
      );

      final right = zoomed.panBy(
        dx: 1000,
        dy: 1000,
        viewWidth: view,
        viewHeight: view,
      );
      final left = zoomed.panBy(
        dx: -1000,
        dy: -1000,
        viewWidth: view,
        viewHeight: view,
      );

      expect(right.panX, 0);
      expect(right.panY, 0);
      expect(left.panX, view * (1 - 2));
      expect(left.panY, view * (1 - 2));
    });

    test('sem zoom, deslocar não tem efeito', () {
      final moved = const ViewTransform().panBy(
        dx: 50,
        dy: 50,
        viewWidth: view,
        viewHeight: view,
      );

      expect(moved, const ViewTransform());
    });

    test('compara por valor', () {
      expect(const ViewTransform(zoom: 2), const ViewTransform(zoom: 2));
      expect(
        const ViewTransform(zoom: 2, panX: -1).hashCode,
        const ViewTransform(zoom: 2, panX: -1).hashCode,
      );
      expect(const ViewTransform(zoom: 2) == const ViewTransform(), isFalse);
    });
  });

  group('ContainMapping com zoom', () {
    test('o zoom multiplica a escala', () {
      final mapping = ContainMapping(
        image: const ImageSize(400, 400),
        viewWidth: view,
        viewHeight: view,
        transform: const ViewTransform(zoom: 2, panX: -100, panY: -50),
      );

      expect(mapping.scale, 2);
      expect(mapping.offsetX, -100);
      expect(mapping.offsetY, -50);
    });

    test('ida e volta com zoom e deslocamento devolve o mesmo ponto', () {
      final mapping = ContainMapping(
        image: const ImageSize(1000, 500),
        viewWidth: view,
        viewHeight: view,
        transform: const ViewTransform(zoom: 3, panX: -300, panY: -250),
      );
      const original = StrokePoint(420, 180);

      final back = mapping.toImagePoint(mapping.toViewPoint(original));

      expect(back.x, closeTo(original.x, 1e-9));
      expect(back.y, closeTo(original.y, 1e-9));
    });
  });
}
