import 'dart:async';

import 'package:pattern_count/features/counting/domain/repositories/pattern_counter.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/region.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke.dart';

class FakePatternCounter implements PatternCounter {
  FakePatternCounter({this.matches = const [], this.error, this.gate});

  final List<Region> matches;
  final Object? error;

  /// Quando informado, a busca só termina depois que ele for completado.
  final Completer<void>? gate;

  int calls = 0;
  double? lastThreshold;
  ImageSize? lastImageSize;

  @override
  Future<List<Region>> findMatches({
    required String imagePath,
    required ImageSize imageSize,
    required Stroke pattern,
    required double threshold,
  }) async {
    calls++;
    lastThreshold = threshold;
    lastImageSize = imageSize;
    await gate?.future;
    final failure = error;
    if (failure != null) throw failure;
    return matches;
  }
}
