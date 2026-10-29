import '../../../drawing/domain/entities/image_size.dart';
import '../../../drawing/domain/entities/region.dart';
import '../../../drawing/domain/entities/stroke.dart';

abstract interface class PatternCounter {
  /// Procura na imagem os trechos parecidos com [pattern], que está em pixels
  /// de uma imagem com [imageSize].
  ///
  /// [threshold] vai de 0 a 1: quanto maior, mais parecido o trecho precisa
  /// ser para contar. Lança [ArgumentError] se o padrão for pequeno demais.
  Future<List<Region>> findMatches({
    required String imagePath,
    required ImageSize imageSize,
    required Stroke pattern,
    required double threshold,
  });
}
