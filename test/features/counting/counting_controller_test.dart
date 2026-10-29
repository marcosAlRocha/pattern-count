import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/counting/presentation/counting_controller.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/region.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';

import 'fake_pattern_counter.dart';

const _imageSize = ImageSize(400, 300);
const _match = Region(left: 0, top: 0, right: 10, bottom: 10);

Stroke newPattern() => Stroke(const [StrokePoint(1, 1), StrokePoint(9, 9)]);

Future<void> count(CountingController controller, Stroke pattern) => controller
    .count(imagePath: '/tmp/foto.jpg', imageSize: _imageSize, pattern: pattern);

void main() {
  group('count', () {
    test('guarda o resultado e volta a ficar ocioso', () async {
      final counter = FakePatternCounter(matches: const [_match, _match]);
      final controller = CountingController(counter);
      final pattern = newPattern();

      await count(controller, pattern);

      expect(controller.status, CountingStatus.idle);
      expect(controller.result!.count, 2);
      expect(controller.errorMessage, isNull);
      expect(counter.lastImageSize, _imageSize);
    });

    test('envia a semelhança mínima escolhida', () async {
      final counter = FakePatternCounter();
      final controller = CountingController(counter)..setThreshold(0.9);

      await count(controller, newPattern());

      expect(counter.lastThreshold, 0.9);
    });

    test('indica que está contando e notifica no início e no fim', () async {
      final gate = Completer<void>();
      final controller = CountingController(FakePatternCounter(gate: gate));
      final statuses = <CountingStatus>[];
      controller.addListener(() => statuses.add(controller.status));

      final running = count(controller, newPattern());
      expect(controller.isRunning, isTrue);
      gate.complete();
      await running;

      expect(statuses, [CountingStatus.running, CountingStatus.idle]);
    });

    test('ignora um pedido enquanto outro está em andamento', () async {
      final gate = Completer<void>();
      final counter = FakePatternCounter(gate: gate);
      final controller = CountingController(counter);

      final first = count(controller, newPattern());
      await count(controller, newPattern());
      gate.complete();
      await first;

      expect(counter.calls, 1);
    });

    test('mostra a mensagem quando o padrão é inválido', () async {
      final controller = CountingController(
        FakePatternCounter(error: ArgumentError('Padrão pequeno demais')),
      );

      await count(controller, newPattern());

      expect(controller.status, CountingStatus.failed);
      expect(controller.errorMessage, 'Padrão pequeno demais');
      expect(controller.result, isNull);
    });

    test('mostra mensagem genérica para outros erros', () async {
      final controller = CountingController(
        FakePatternCounter(error: StateError('falha interna')),
      );

      await count(controller, newPattern());

      expect(controller.status, CountingStatus.failed);
      expect(controller.errorMessage, contains('Não foi possível contar'));
    });

    test('uma nova contagem limpa o erro anterior', () async {
      final failing = CountingController(
        FakePatternCounter(error: ArgumentError('ruim')),
      );
      await count(failing, newPattern());
      expect(failing.errorMessage, isNotNull);

      final ok = CountingController(
        FakePatternCounter(matches: const [_match]),
      );
      await count(ok, newPattern());
      expect(ok.errorMessage, isNull);
      expect(ok.status, CountingStatus.idle);
    });
  });

  group('resultFor', () {
    test('só vale para a mesma imagem e o mesmo modelo', () async {
      final controller = CountingController(
        FakePatternCounter(matches: const [_match]),
      );
      final pattern = newPattern();
      await count(controller, pattern);

      expect(controller.resultFor('/tmp/foto.jpg', pattern), isNotNull);
      expect(controller.resultFor('/tmp/outra.jpg', pattern), isNull);
      expect(controller.resultFor('/tmp/foto.jpg', newPattern()), isNull);
      expect(controller.resultFor('/tmp/foto.jpg', null), isNull);
    });

    test('sem contagem não há resultado', () {
      final controller = CountingController(FakePatternCounter());

      expect(controller.resultFor('/tmp/foto.jpg', newPattern()), isNull);
    });
  });

  group('setThreshold', () {
    test('guarda o valor e notifica uma única vez', () {
      final controller = CountingController(FakePatternCounter());
      var notified = 0;
      controller.addListener(() => notified++);

      controller
        ..setThreshold(0.8)
        ..setThreshold(0.8);

      expect(controller.threshold, 0.8);
      expect(notified, 1);
    });

    test('limita o valor ao intervalo permitido', () {
      final controller = CountingController(FakePatternCounter());

      controller.setThreshold(2);
      expect(controller.threshold, CountingController.maxThreshold);

      controller.setThreshold(0);
      expect(controller.threshold, CountingController.minThreshold);
    });
  });
}
