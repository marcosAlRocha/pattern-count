import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/counting/domain/entities/count_result.dart';
import 'package:pattern_count/features/counting/domain/match_suppression.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';

MatchCandidate box(double left, double top, double score, {double size = 10}) =>
    MatchCandidate(
      left: left,
      top: top,
      width: size,
      height: size,
      score: score,
    );

void main() {
  group('MatchCandidate', () {
    test('calcula bordas e área', () {
      final c = box(5, 6, 0.9);

      expect(c.right, 15);
      expect(c.bottom, 16);
      expect(c.area, 100);
    });

    test('IoU de caixas idênticas é 1 e de caixas separadas é 0', () {
      expect(box(0, 0, 1).iou(box(0, 0, 1)), 1);
      expect(box(0, 0, 1).iou(box(50, 50, 1)), 0);
      expect(box(0, 0, 1).iou(box(10, 0, 1)), 0);
    });

    test('IoU de sobreposição parcial', () {
      // Interseção 5x10 = 50; união 100 + 100 - 50 = 150.
      expect(box(0, 0, 1).iou(box(5, 0, 1)), closeTo(50 / 150, 1e-9));
    });
  });

  group('suppressOverlaps', () {
    test('sem candidatos devolve lista vazia', () {
      expect(suppressOverlaps(const []), isEmpty);
    });

    test('de um grupo sobreposto fica o de maior semelhança', () {
      final kept = suppressOverlaps([
        box(0, 0, 0.80),
        box(2, 1, 0.95),
        box(1, 2, 0.85),
      ]);

      expect(kept, hasLength(1));
      expect(kept.single.score, 0.95);
    });

    test('achados vizinhos que só se tocam são todos mantidos', () {
      final kept = suppressOverlaps([
        box(0, 0, 0.9),
        box(10, 0, 0.9),
        box(20, 0, 0.9),
      ]);

      expect(kept, hasLength(3));
    });

    test('respeita o limite de IoU informado', () {
      final candidates = [box(0, 0, 0.9), box(5, 0, 0.8)];

      // IoU das duas caixas é 1/3.
      expect(suppressOverlaps(candidates, maxIou: 0.4), hasLength(2));
      expect(suppressOverlaps(candidates, maxIou: 0.25), hasLength(1));
    });

    test('um achado menor contido em outro maior é descartado', () {
      // O menor ocupa 25% do maior: o IoU (0,25) não o pegaria.
      final kept = suppressOverlaps([
        box(0, 0, 0.9, size: 40),
        box(10, 10, 0.95, size: 20),
      ]);

      expect(kept, hasLength(1));
      expect(kept.single.score, 0.95);
    });

    test('achados de tamanhos diferentes, lado a lado, são mantidos', () {
      final kept = suppressOverlaps([
        box(0, 0, 0.9, size: 40),
        box(40, 0, 0.9, size: 20),
      ]);

      expect(kept, hasLength(2));
    });

    test('mede quanto do menor está coberto', () {
      final big = box(0, 0, 1, size: 40);
      final small = box(10, 10, 1, size: 20);

      expect(small.overlapOfSmaller(big), 1);
      expect(big.overlapOfSmaller(small), 1);
      expect(box(100, 100, 1).overlapOfSmaller(big), 0);
    });

    test('não altera a lista original', () {
      final candidates = [box(0, 0, 0.5), box(100, 0, 0.9)];

      suppressOverlaps(candidates);

      expect(candidates.first.score, 0.5);
    });
  });

  group('CountResult', () {
    final pattern = Stroke(const [StrokePoint(0, 0), StrokePoint(5, 5)]);

    test('conta os achados e sabe para qual imagem e modelo vale', () {
      final result = CountResult(
        imagePath: '/tmp/a.jpg',
        pattern: pattern,
        matches: const [],
      );

      expect(result.count, 0);
      expect(result.isFor('/tmp/a.jpg', pattern), isTrue);
      expect(result.isFor('/tmp/b.jpg', pattern), isFalse);
      expect(
        result.isFor(
          '/tmp/a.jpg',
          Stroke(const [StrokePoint(0, 0), StrokePoint(5, 5)]),
        ),
        isFalse,
      );
    });
  });
}
