/// Um trecho da imagem que se parece com o modelo.
class MatchCandidate {
  const MatchCandidate({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.score,
  });

  final double left;
  final double top;
  final double width;
  final double height;

  /// Semelhança com o modelo, de 0 a 1.
  final double score;

  double get right => left + width;
  double get bottom => top + height;
  double get area => width * height;

  double intersectionArea(MatchCandidate other) {
    final w =
        (right < other.right ? right : other.right) -
        (left > other.left ? left : other.left);
    final h =
        (bottom < other.bottom ? bottom : other.bottom) -
        (top > other.top ? top : other.top);
    return w <= 0 || h <= 0 ? 0 : w * h;
  }

  double iou(MatchCandidate other) {
    final inter = intersectionArea(other);
    return inter / (area + other.area - inter);
  }

  /// Quanto do menor dos dois está coberto pelo outro. Fica perto de 1 quando
  /// um achado está contido no outro, caso em que o IoU engana.
  double overlapOfSmaller(MatchCandidate other) =>
      intersectionArea(other) / (area < other.area ? area : other.area);
}

/// Fica só com o melhor achado de cada grupo que se sobrepõe. Os mesmos
/// padrões aparecem várias vezes, em escalas e posições vizinhas, e um achado
/// menor costuma aparecer dentro do maior.
List<MatchCandidate> suppressOverlaps(
  List<MatchCandidate> candidates, {
  double maxIou = 0.25,
  double maxOverlapOfSmaller = 0.6,
}) {
  final sorted = [...candidates]..sort((a, b) => b.score.compareTo(a.score));
  final kept = <MatchCandidate>[];
  for (final candidate in sorted) {
    final isDuplicate = kept.any(
      (other) =>
          candidate.iou(other) > maxIou ||
          candidate.overlapOfSmaller(other) > maxOverlapOfSmaller,
    );
    if (!isDuplicate) kept.add(candidate);
  }
  return kept;
}
