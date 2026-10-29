import 'dart:isolate';
import 'dart:math' as math;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../../drawing/domain/entities/image_size.dart';
import '../../drawing/domain/entities/region.dart';
import '../../drawing/domain/entities/shape_kind.dart';
import '../../drawing/domain/entities/stroke.dart';
import '../domain/match_suppression.dart';
import '../domain/repositories/pattern_counter.dart';

/// Lado máximo, em pixels, da imagem usada na busca. Fotos maiores são
/// reduzidas para a contagem ficar rápida; o resultado volta na escala original.
const _maxSearchSide = 1000;

/// Tamanhos do modelo testados, para achar padrões mais perto ou mais longe.
const _scales = [0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.12, 1.25, 1.4, 1.6, 1.8, 2.0];

/// A correlação normalizada vai até 1; acima disso (com folga numérica) o
/// valor é lixo do OpenCV e não um acerto.
const _maxValidScore = 1.05;

const _minTemplateSide = 8;
const _maxMatchesPerScale = 300;

/// Conta padrões com `matchTemplate` do OpenCV em várias escalas. A busca roda
/// em outra isolate para não travar a tela.
class OpenCvPatternCounter implements PatternCounter {
  const OpenCvPatternCounter();

  @override
  Future<List<Region>> findMatches({
    required String imagePath,
    required ImageSize imageSize,
    required Stroke pattern,
    required double threshold,
  }) async {
    // O erro volta como dado, não como exceção, para atravessar a isolate sem
    // perder o tipo.
    final outcome = await Isolate.run(() {
      try {
        return (
          matches: findPatternMatches(
            imagePath: imagePath,
            imageSize: imageSize,
            pattern: pattern,
            threshold: threshold,
          ),
          error: null as String?,
        );
      } on ArgumentError catch (error) {
        return (
          matches: const <Region>[],
          error: error.message?.toString() ?? 'Padrão inválido',
        );
      }
    });
    final error = outcome.error;
    if (error != null) throw ArgumentError(error);
    return outcome.matches;
  }
}

/// Núcleo síncrono da busca. Público para poder ser testado diretamente.
List<Region> findPatternMatches({
  required String imagePath,
  required ImageSize imageSize,
  required Stroke pattern,
  required double threshold,
}) {
  final mats = <cv.Mat>[];
  T track<T extends cv.Mat>(T mat) {
    mats.add(mat);
    return mat;
  }

  try {
    final source = track(cv.imread(imagePath));
    if (source.rows == 0 || source.cols == 0) {
      throw ArgumentError('Não foi possível ler a imagem');
    }

    // Converte coordenadas da imagem exibida para pixels de trabalho. Se a foto
    // foi lida girada ou com outra proporção, o resultado seria errado.
    final xRatio = source.cols / imageSize.width;
    final yRatio = source.rows / imageSize.height;
    if ((xRatio - yRatio).abs() > 0.01) {
      throw ArgumentError(
        'A foto foi lida com orientação diferente da exibida',
      );
    }
    final reduction = math.min(
      1.0,
      _maxSearchSide / math.max(source.cols, source.rows),
    );
    final work = reduction < 1
        ? track(
            cv.resize(source, (
              (source.cols * reduction).round(),
              (source.rows * reduction).round(),
            ), interpolation: cv.INTER_AREA),
          )
        : source;
    final k = xRatio * reduction;

    final box = pattern.boundingBox.clampedTo(imageSize);
    final left = math.max(0, (box.left * k).round());
    final top = math.max(0, (box.top * k).round());
    final rect = cv.Rect(
      left,
      top,
      math.min(work.cols - left, (box.width * k).round()),
      math.min(work.rows - top, (box.height * k).round()),
    );
    if (rect.width < _minTemplateSide || rect.height < _minTemplateSide) {
      throw ArgumentError('O padrão marcado é pequeno demais para ser buscado');
    }

    final template = track(work.region(rect).clone());
    final mask = _buildMask(pattern, rect, k, track);

    final candidates = <MatchCandidate>[];
    for (final scale in _scales) {
      final width = (rect.width * scale).round();
      final height = (rect.height * scale).round();
      if (width < _minTemplateSide ||
          height < _minTemplateSide ||
          width > work.cols ||
          height > work.rows) {
        continue;
      }
      final scaledTemplate = scale == 1
          ? template
          : track(
              cv.resize(template, (
                width,
                height,
              ), interpolation: scale < 1 ? cv.INTER_AREA : cv.INTER_LINEAR),
            );
      final scaledMask = mask == null || scale == 1
          ? mask
          : track(
              cv.resize(mask, (width, height), interpolation: cv.INTER_NEAREST),
            );

      final result = track(
        cv.matchTemplate(
          work,
          scaledTemplate,
          cv.TM_CCOEFF_NORMED,
          mask: scaledMask,
        ),
      );
      _collectPeaks(
        _sanitize(result, track),
        width,
        height,
        threshold,
        candidates,
        track,
      );
    }

    return [
      for (final match in suppressOverlaps(candidates))
        Region(
          left: match.left / k,
          top: match.top / k,
          right: match.right / k,
          bottom: match.bottom / k,
        ).clampedTo(imageSize),
    ];
  } finally {
    for (final mat in mats) {
      mat.dispose();
    }
  }
}

/// Máscara que deixa fora da comparação o que não faz parte do desenho (os
/// cantos de um círculo, por exemplo). `null` quando o retângulo todo vale.
cv.Mat? _buildMask(
  Stroke pattern,
  cv.Rect rect,
  double k,
  T Function<T extends cv.Mat>(T mat) track,
) {
  if (pattern.kind == ShapeKind.rectangle) return null;

  final mask = track(cv.Mat.zeros(rect.height, rect.width, cv.MatType.CV_8UC1));
  final white = cv.Scalar.all(255);
  if (pattern.kind == ShapeKind.circle) {
    final center = pattern.points.first;
    cv.circle(
      mask,
      cv.Point(
        (center.x * k).round() - rect.x,
        (center.y * k).round() - rect.y,
      ),
      math.max(1, (pattern.radius * k).round()),
      white,
      thickness: -1,
    );
  } else {
    final outline = [
      for (final point in pattern.points)
        cv.Point(
          (point.x * k).round() - rect.x,
          (point.y * k).round() - rect.y,
        ),
    ];
    cv.fillPoly(mask, cv.VecVecPoint.fromList([outline]), white);
  }

  // Um traço aberto quase não enche área: nesse caso vale o retângulo todo.
  final filled = cv.countNonZero(mask);
  return filled < rect.width * rect.height * 0.2 ? null : mask;
}

/// Com máscara, o `TM_CCOEFF_NORMED` devolve NaN e +infinito onde a janela é
/// lisa (divisão por zero). Esses valores nunca são semelhança de verdade e,
/// se passassem, virariam falsos achados: NaN vira -1 e o que passa de 1 (com
/// folga para erro numérico) vira 0, abaixo de qualquer semelhança mínima.
cv.Mat _sanitize(cv.Mat result, T Function<T extends cv.Mat>(T mat) track) {
  cv.patchNaNs(result, -1);
  final (_, valid) = cv.threshold(
    result,
    _maxValidScore,
    0,
    cv.THRESH_TOZERO_INV,
  );
  return track(valid);
}

/// Pega os melhores picos do resultado, um de cada vez, apagando a vizinhança
/// de cada um para não repetir o mesmo achado.
void _collectPeaks(
  cv.Mat result,
  int width,
  int height,
  double threshold,
  List<MatchCandidate> candidates,
  T Function<T extends cv.Mat>(T mat) track,
) {
  for (var found = 0; found < _maxMatchesPerScale; found++) {
    final (_, maxValue, _, maxLocation) = cv.minMaxLoc(result);
    if (maxValue < threshold) return;

    candidates.add(
      MatchCandidate(
        left: maxLocation.x.toDouble(),
        top: maxLocation.y.toDouble(),
        width: width.toDouble(),
        height: height.toDouble(),
        score: math.min(maxValue, 1),
      ),
    );

    final x0 = math.max(0, maxLocation.x - width ~/ 2);
    final y0 = math.max(0, maxLocation.y - height ~/ 2);
    final x1 = math.min(result.cols, maxLocation.x + width ~/ 2 + 1);
    final y1 = math.min(result.rows, maxLocation.y + height ~/ 2 + 1);
    track(result.region(cv.Rect(x0, y0, x1 - x0, y1 - y0)))
        .setTo(cv.Scalar.all(-1));
  }
}
