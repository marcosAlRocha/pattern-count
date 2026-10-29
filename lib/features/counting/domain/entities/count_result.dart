import '../../../drawing/domain/entities/region.dart';
import '../../../drawing/domain/entities/stroke.dart';

/// Resultado de uma contagem, junto com o que foi usado para calculá-lo, para
/// saber quando ele deixou de valer (outra imagem ou outro modelo).
class CountResult {
  const CountResult({
    required this.imagePath,
    required this.pattern,
    required this.matches,
  });

  final String imagePath;
  final Stroke pattern;

  /// Regiões encontradas, em pixels da imagem. Inclui o próprio modelo.
  final List<Region> matches;

  int get count => matches.length;

  bool isFor(String? imagePath, Stroke? pattern) =>
      imagePath == this.imagePath && identical(pattern, this.pattern);
}
