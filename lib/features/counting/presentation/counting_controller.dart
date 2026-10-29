import 'package:flutter/foundation.dart';

import '../../drawing/domain/entities/image_size.dart';
import '../../drawing/domain/entities/stroke.dart';
import '../domain/entities/count_result.dart';
import '../domain/repositories/pattern_counter.dart';

enum CountingStatus { idle, running, failed }

class CountingController extends ChangeNotifier {
  CountingController(this._counter);

  static const double minThreshold = 0.5;
  static const double maxThreshold = 0.95;
  static const double defaultThreshold = 0.75;

  final PatternCounter _counter;
  CountingStatus _status = CountingStatus.idle;
  CountResult? _result;
  String? _errorMessage;
  double _threshold = defaultThreshold;

  CountingStatus get status => _status;
  CountResult? get result => _result;
  String? get errorMessage => _errorMessage;
  double get threshold => _threshold;
  bool get isRunning => _status == CountingStatus.running;

  /// O resultado só vale para a imagem e o modelo com que foi calculado.
  CountResult? resultFor(String? imagePath, Stroke? pattern) {
    final current = _result;
    return current != null && current.isFor(imagePath, pattern)
        ? current
        : null;
  }

  void setThreshold(double value) {
    final clamped = value.clamp(minThreshold, maxThreshold).toDouble();
    if (clamped == _threshold) return;
    _threshold = clamped;
    notifyListeners();
  }

  Future<void> count({
    required String imagePath,
    required ImageSize imageSize,
    required Stroke pattern,
  }) async {
    if (isRunning) return;
    _status = CountingStatus.running;
    _errorMessage = null;
    notifyListeners();
    try {
      final matches = await _counter.findMatches(
        imagePath: imagePath,
        imageSize: imageSize,
        pattern: pattern,
        threshold: _threshold,
      );
      _result = CountResult(
        imagePath: imagePath,
        pattern: pattern,
        matches: matches,
      );
      _status = CountingStatus.idle;
    } on ArgumentError catch (error) {
      _result = null;
      _errorMessage = error.message?.toString() ?? 'Padrão inválido';
      _status = CountingStatus.failed;
    } catch (_) {
      _result = null;
      _errorMessage = 'Não foi possível contar os padrões nesta imagem';
      _status = CountingStatus.failed;
    }
    notifyListeners();
  }
}
