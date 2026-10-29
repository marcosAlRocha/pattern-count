import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;
import 'package:pattern_count/features/counting/data/opencv_pattern_counter.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/region.dart';
import 'package:pattern_count/features/drawing/domain/entities/shape_kind.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';

// Estes testes usam o OpenCV nativo. No Windows isso exige o Visual Studio com
// C++; sem ele, rode a suíte no celular (integration_test/all_tests_test.dart).

const _background = 60;
final _white = cv.Scalar(200, 200, 200, 0);
final _dark = cv.Scalar(90, 90, 90, 0);
final _bright = cv.Scalar(255, 255, 255, 0);

late Directory tempDir;

/// Janela de 40x60 (vezes [scale]) com um quadrado escuro e um ponto claro
/// fora do centro, para o modelo não ser simétrico.
void drawWindow(cv.Mat image, int x, int y, {double scale = 1}) {
  int s(num v) => (v * scale).round();
  cv.rectangle(image, cv.Rect(x, y, s(40), s(60)), _white, thickness: -1);
  cv.rectangle(
    image,
    cv.Rect(x + s(12), y + s(10), s(16), s(16)),
    _dark,
    thickness: -1,
  );
  cv.rectangle(
    image,
    cv.Rect(x + s(6), y + s(40), s(8), s(8)),
    _bright,
    thickness: -1,
  );
}

String writeImage(cv.Mat image, String name) {
  final path = '${tempDir.path}${Platform.pathSeparator}$name.png';
  cv.imwrite(path, image);
  return path;
}

double iou(Region a, Region b) {
  final w =
      (a.right < b.right ? a.right : b.right) -
      (a.left > b.left ? a.left : b.left);
  final h =
      (a.bottom < b.bottom ? a.bottom : b.bottom) -
      (a.top > b.top ? a.top : b.top);
  if (w <= 0 || h <= 0) return 0;
  final inter = w * h;
  return inter / (a.width * a.height + b.width * b.height - inter);
}

bool hasMatchAt(List<Region> matches, Region expected) =>
    matches.any((m) => iou(m, expected) > 0.6);

Region windowAt(double x, double y, {double scale = 1}) =>
    Region(left: x, top: y, right: x + 40 * scale, bottom: y + 60 * scale);

void main() {
  setUpAll(
    () => tempDir = Directory.systemTemp.createTempSync('pattern_count_'),
  );
  tearDownAll(() => tempDir.deleteSync(recursive: true));

  group('janelas em um prédio sintético', () {
    late String path;
    const imageSize = ImageSize(400, 300);
    final positions = [
      (20.0, 30.0),
      (120.0, 30.0),
      (220.0, 30.0),
      (20.0, 150.0),
      (120.0, 150.0),
      (220.0, 150.0),
    ];

    setUpAll(() {
      final image = cv.Mat.fromScalar(
        300,
        400,
        cv.MatType.CV_8UC3,
        cv.Scalar.all(_background.toDouble()),
      );
      for (final (x, y) in positions) {
        drawWindow(image, x.round(), y.round());
      }
      // Uma janela maior (mais perto) e algo que não é janela.
      drawWindow(image, 320, 170, scale: 1.25);
      cv.circle(image, cv.Point(340, 60), 20, _bright, thickness: -1);
      path = writeImage(image, 'predio');
      image.dispose();
    });

    final windowPattern = Stroke(const [
      StrokePoint(20, 30),
      StrokePoint(60, 90),
    ], kind: ShapeKind.rectangle);

    test('acha as seis janelas iguais e a janela maior', () {
      final matches = findPatternMatches(
        imagePath: path,
        imageSize: imageSize,
        pattern: windowPattern,
        threshold: 0.8,
      );

      expect(matches, hasLength(7));
      for (final (x, y) in positions) {
        expect(hasMatchAt(matches, windowAt(x, y)), isTrue, reason: '$x,$y');
      }
      expect(hasMatchAt(matches, windowAt(320, 170, scale: 1.25)), isTrue);
    });

    test('não conta o círculo claro como janela', () {
      final matches = findPatternMatches(
        imagePath: path,
        imageSize: imageSize,
        pattern: windowPattern,
        threshold: 0.8,
      );

      const circle = Region(left: 320, top: 40, right: 360, bottom: 80);
      expect(matches.any((m) => iou(m, circle) > 0.2), isFalse);
    });

    test('o modelo sempre é encontrado, mesmo com semelhança alta', () {
      final matches = findPatternMatches(
        imagePath: path,
        imageSize: imageSize,
        pattern: windowPattern,
        threshold: 0.95,
      );

      expect(hasMatchAt(matches, windowAt(20, 30)), isTrue);
    });

    test('funciona pelo contador, em outra isolate', () async {
      final matches = await const OpenCvPatternCounter().findMatches(
        imagePath: path,
        imageSize: imageSize,
        pattern: windowPattern,
        threshold: 0.8,
      );

      expect(matches, hasLength(7));
    });

    test('padrão desenhado à mão livre também é encontrado', () {
      final freehand = Stroke(const [
        StrokePoint(18, 28),
        StrokePoint(62, 28),
        StrokePoint(62, 92),
        StrokePoint(18, 92),
        StrokePoint(18, 28),
      ]);

      final matches = findPatternMatches(
        imagePath: path,
        imageSize: imageSize,
        pattern: freehand,
        threshold: 0.7,
      );

      expect(hasMatchAt(matches, windowAt(120, 150)), isTrue);
    });

    test('rejeita padrão pequeno demais', () {
      final tiny = Stroke(const [
        StrokePoint(20, 30),
        StrokePoint(24, 34),
      ], kind: ShapeKind.rectangle);

      expect(
        () => findPatternMatches(
          imagePath: path,
          imageSize: imageSize,
          pattern: tiny,
          threshold: 0.8,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('pequeno demais'),
          ),
        ),
      );
    });

    test('rejeita foto lida com orientação diferente da exibida', () {
      expect(
        () => findPatternMatches(
          imagePath: path,
          imageSize: const ImageSize(300, 400),
          pattern: windowPattern,
          threshold: 0.8,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('orientação'),
          ),
        ),
      );
    });

    test('rejeita imagem que não existe', () {
      expect(
        () => findPatternMatches(
          imagePath: '${tempDir.path}${Platform.pathSeparator}nao_existe.png',
          imageSize: imageSize,
          pattern: windowPattern,
          threshold: 0.8,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('o contador devolve ArgumentError para padrão inválido', () {
      final tiny = Stroke(const [
        StrokePoint(20, 30),
        StrokePoint(24, 34),
      ], kind: ShapeKind.rectangle);

      expect(
        const OpenCvPatternCounter().findMatches(
          imagePath: path,
          imageSize: imageSize,
          pattern: tiny,
          threshold: 0.8,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('laranjas sintéticas', () {
    late String path;
    const imageSize = ImageSize(320, 220);
    final orange = cv.Scalar(0, 128, 255, 0);
    final blue = cv.Scalar(255, 60, 0, 0);
    final centers = [(50, 50), (140, 60), (240, 50), (70, 150), (180, 160)];

    setUpAll(() {
      final image = cv.Mat.fromScalar(
        220,
        320,
        cv.MatType.CV_8UC3,
        cv.Scalar.all(40),
      );
      for (final (x, y) in centers) {
        cv.circle(image, cv.Point(x, y), 18, orange, thickness: -1);
        // Um brilho deslocado dá textura ao "fruto".
        cv.circle(image, cv.Point(x - 6, y - 6), 5, _bright, thickness: -1);
      }
      cv.circle(image, cv.Point(270, 160), 18, blue, thickness: -1);
      cv.circle(image, cv.Point(264, 154), 5, _bright, thickness: -1);
      path = writeImage(image, 'laranjas');
      image.dispose();
    });

    test('círculo sobre uma laranja conta só as laranjas, não a azul', () {
      final pattern = Stroke(const [
        StrokePoint(50, 50),
        StrokePoint(68, 50),
      ], kind: ShapeKind.circle);

      final matches = findPatternMatches(
        imagePath: path,
        imageSize: imageSize,
        pattern: pattern,
        threshold: 0.85,
      );

      expect(
        matches,
        hasLength(5),
        reason: [
          for (final m in matches)
            '(${m.left.round()},${m.top.round()}) '
                '${m.width.round()}x${m.height.round()}',
        ].join('  '),
      );
      for (final (x, y) in centers) {
        final expected = Region(
          left: x - 18.0,
          top: y - 18.0,
          right: x + 18.0,
          bottom: y + 18.0,
        );
        expect(hasMatchAt(matches, expected), isTrue, reason: '$x,$y');
      }
    });
  });

  group('imagem grande', () {
    test('é reduzida para a busca e o resultado volta na escala original', () {
      final image = cv.Mat.fromScalar(
        1500,
        2000,
        cv.MatType.CV_8UC3,
        cv.Scalar.all(_background.toDouble()),
      );
      drawWindow(image, 200, 300, scale: 2);
      drawWindow(image, 1200, 800, scale: 2);
      final path = writeImage(image, 'grande');
      image.dispose();

      final matches = findPatternMatches(
        imagePath: path,
        imageSize: const ImageSize(2000, 1500),
        pattern: Stroke(const [
          StrokePoint(200, 300),
          StrokePoint(280, 420),
        ], kind: ShapeKind.rectangle),
        threshold: 0.8,
      );

      expect(matches, hasLength(2));
      expect(hasMatchAt(matches, windowAt(200, 300, scale: 2)), isTrue);
      expect(hasMatchAt(matches, windowAt(1200, 800, scale: 2)), isTrue);
    });
  });
}
