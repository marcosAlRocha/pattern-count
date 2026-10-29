import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/region.dart';
import 'package:pattern_count/features/drawing/domain/entities/shape_kind.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';

void main() {
  group('Stroke', () {
    test('calcula a região que envolve todos os pontos', () {
      final stroke = Stroke(const [
        StrokePoint(10, 20),
        StrokePoint(50, 5),
        StrokePoint(30, 40),
      ]);

      expect(
        stroke.boundingBox,
        const Region(left: 10, top: 5, right: 50, bottom: 40),
      );
    });

    test('região de um único ponto tem largura e altura zero', () {
      final region = Stroke(const [StrokePoint(7, 9)]).boundingBox;

      expect(region.width, 0);
      expect(region.height, 0);
    });

    test('withPoint devolve um novo traço sem alterar o original', () {
      final original = Stroke(const [StrokePoint(0, 0)]);

      final extended = original.withPoint(const StrokePoint(1, 1));

      expect(original.points, hasLength(1));
      expect(extended.points, hasLength(2));
    });

    test('lista de pontos não pode ser modificada por fora', () {
      final stroke = Stroke(const [StrokePoint(0, 0)]);

      expect(
        () => stroke.points.add(const StrokePoint(1, 1)),
        throwsUnsupportedError,
      );
    });
  });

  group('formas', () {
    test('retângulo mantém só o ponto inicial e o atual', () {
      final rect = Stroke(const [
        StrokePoint(10, 10),
      ], kind: ShapeKind.rectangle).withPoint(const StrokePoint(20, 30));

      final moved = rect.withPoint(const StrokePoint(50, 40));

      expect(moved.points, hasLength(2));
      expect(moved.kind, ShapeKind.rectangle);
      expect(
        moved.boundingBox,
        const Region(left: 10, top: 10, right: 50, bottom: 40),
      );
    });

    test('retângulo arrastado para cima e para a esquerda é normalizado', () {
      final rect = Stroke(const [
        StrokePoint(50, 40),
      ], kind: ShapeKind.rectangle).withPoint(const StrokePoint(10, 5));

      expect(
        rect.boundingBox,
        const Region(left: 10, top: 5, right: 50, bottom: 40),
      );
    });

    test('círculo tem o centro no primeiro ponto e raio até o último', () {
      final circle = Stroke(const [
        StrokePoint(100, 100),
      ], kind: ShapeKind.circle).withPoint(const StrokePoint(103, 104));

      expect(circle.radius, 5);
      expect(
        circle.boundingBox,
        const Region(left: 95, top: 95, right: 105, bottom: 105),
      );
    });

    test('círculo de um único ponto tem raio zero', () {
      final circle = Stroke(const [StrokePoint(7, 9)], kind: ShapeKind.circle);

      expect(circle.radius, 0);
      expect(circle.boundingBox.width, 0);
    });

    test('traço livre continua acumulando pontos', () {
      final stroke = Stroke(const [StrokePoint(0, 0)])
          .withPoint(const StrokePoint(1, 1))
          .withPoint(const StrokePoint(2, 2));

      expect(stroke.kind, ShapeKind.freehand);
      expect(stroke.points, hasLength(3));
    });
  });

  group('translatedWithin', () {
    const image = ImageSize(100, 100);
    final rect = Stroke(const [
      StrokePoint(10, 10),
      StrokePoint(30, 20),
    ], kind: ShapeKind.rectangle);

    test('desloca todos os pontos', () {
      final moved = rect.translatedWithin(5, 7, image);

      expect(moved.points, const [StrokePoint(15, 17), StrokePoint(35, 27)]);
      expect(moved.kind, ShapeKind.rectangle);
    });

    test('para na borda da imagem em cada direção', () {
      expect(rect.translatedWithin(-50, 0, image).boundingBox.left, 0);
      expect(rect.translatedWithin(500, 0, image).boundingBox.right, 100);
      expect(rect.translatedWithin(0, -50, image).boundingBox.top, 0);
      expect(rect.translatedWithin(0, 500, image).boundingBox.bottom, 100);
    });

    test('sem deslocamento possível devolve o mesmo objeto', () {
      final atCorner = rect.translatedWithin(-10, -10, image);

      expect(
        identical(atCorner.translatedWithin(-5, -5, image), atCorner),
        isTrue,
      );
      expect(identical(rect.translatedWithin(0, 0, image), rect), isTrue);
    });

    test('círculo usa a região do círculo, não só o centro', () {
      final circle = Stroke(const [
        StrokePoint(50, 50),
        StrokePoint(60, 50),
      ], kind: ShapeKind.circle);

      final moved = circle.translatedWithin(-500, 0, image);

      expect(moved.points.first, const StrokePoint(10, 50));
      expect(moved.boundingBox.left, 0);
    });

    test('desenho que já passa da borda pode ficar onde está', () {
      final protruding = Stroke(const [
        StrokePoint(5, 50),
        StrokePoint(25, 50),
      ], kind: ShapeKind.circle);

      expect(
        identical(protruding.translatedWithin(-5, 0, image), protruding),
        isTrue,
      );
      final moved = protruding.translatedWithin(10, 0, image);
      expect(moved.points.first.x, 15);
    });

    test('desenho maior que a imagem ainda pode ser movido sem erro', () {
      final huge = Stroke(const [
        StrokePoint(50, 50),
        StrokePoint(250, 50),
      ], kind: ShapeKind.circle);

      expect(() => huge.translatedWithin(10, 10, image), returnsNormally);
    });
  });

  group('Region', () {
    test('clampedTo recorta para dentro da imagem', () {
      const region = Region(left: -10, top: 5, right: 120, bottom: 90);

      expect(
        region.clampedTo(const ImageSize(100, 80)),
        const Region(left: 0, top: 5, right: 100, bottom: 80),
      );
    });

    test('calcula largura e altura', () {
      const region = Region(left: 2, top: 3, right: 12, bottom: 8);

      expect(region.width, 10);
      expect(region.height, 5);
    });

    test('regiões iguais têm igualdade e hash iguais', () {
      const a = Region(left: 1, top: 2, right: 3, bottom: 4);
      const b = Region(left: 1, top: 2, right: 3, bottom: 4);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('StrokePoint', () {
    test('pontos iguais têm igualdade e hash iguais', () {
      expect(const StrokePoint(1, 2), const StrokePoint(1, 2));
      expect(
        const StrokePoint(1, 2).hashCode,
        const StrokePoint(1, 2).hashCode,
      );
      expect(const StrokePoint(1, 2) == const StrokePoint(2, 1), isFalse);
    });
  });
}
