import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/counting/presentation/counting_controller.dart';
import 'package:pattern_count/features/drawing/domain/entities/drawing_tool.dart';
import 'package:pattern_count/features/drawing/domain/entities/region.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/shape_kind.dart';
import 'package:pattern_count/features/drawing/domain/repositories/image_selector.dart';
import 'package:pattern_count/features/drawing/presentation/drawing_controller.dart';
import 'package:pattern_count/features/drawing/presentation/drawing_page.dart';
import 'package:pattern_count/main.dart';

import 'features/counting/fake_pattern_counter.dart';

class FakeImageSelector implements ImageSelector {
  @override
  Future<String?> pickFromGallery() async => '/caminho/inexistente.jpg';
}

Future<Uint8List> pngBytes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = Colors.white,
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

final surfaceFinder = find.byKey(const Key('drawing-surface'));

/// Abre a tela com uma imagem de 400x300 já carregada.
Future<DrawingController> pumpDrawingPage(
  WidgetTester tester, {
  CountingController? counting,
}) async {
  final bytes = (await tester.runAsync(() => pngBytes(400, 300)))!;
  final provider = MemoryImage(bytes);
  final controller = DrawingController(FakeImageSelector());
  await tester.pumpWidget(
    MaterialApp(
      home: DrawingPage(
        controller: controller,
        countingController:
            counting ?? CountingController(FakePatternCounter()),
        imageProviderBuilder: (_) => provider,
      ),
    ),
  );

  await tester.tap(find.text('Escolher imagem da galeria'));
  await tester.pump();
  await tester.runAsync(
    () => precacheImage(provider, tester.element(find.byType(DrawingPage))),
  );
  await tester.pump();
  await tester.pump();
  return controller;
}

/// Arrasta um dedo em vários passos, como um toque real.
Future<void> drag(WidgetTester tester, Offset by, {int steps = 10}) async {
  final gesture = await tester.startGesture(tester.getCenter(surfaceFinder));
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(by / steps.toDouble());
    await tester.pump();
  }
  await gesture.up();
  await tester.pump();
}

/// Afasta dois dedos a partir do centro da superfície.
Future<void> pinchOut(WidgetTester tester) async {
  final center = tester.getCenter(surfaceFinder);
  final first = await tester.startGesture(center - const Offset(20, 0));
  final second = await tester.startGesture(
    center + const Offset(20, 0),
    pointer: 2,
  );
  for (var i = 0; i < 10; i++) {
    await first.moveBy(const Offset(-6, 0));
    await second.moveBy(const Offset(6, 0));
    await tester.pump();
  }
  await first.up();
  await second.up();
  await tester.pump();
}

void main() {
  testWidgets('sem imagem, oferece escolher da galeria', (tester) async {
    await tester.pumpWidget(
      PatternCountApp(
        controller: DrawingController(FakeImageSelector()),
        countingController: CountingController(FakePatternCounter()),
      ),
    );

    expect(find.text('Pattern Count'), findsOneWidget);
    expect(find.text('Escolher imagem da galeria'), findsOneWidget);
  });

  testWidgets('imagem que não carrega ignora o desenho', (tester) async {
    await tester.pumpWidget(
      PatternCountApp(
        controller: DrawingController(FakeImageSelector()),
        countingController: CountingController(FakePatternCounter()),
      ),
    );

    await tester.tap(find.text('Escolher imagem da galeria'));
    await tester.pumpAndSettle();
    await drag(tester, const Offset(40, 30));

    expect(find.text('Desenhe um padrão sobre a imagem'), findsOneWidget);
  });

  testWidgets('desenho é medido em pixels da imagem, não da tela', (
    tester,
  ) async {
    final controller = await pumpDrawingPage(tester);
    expect(controller.imageSize, const ImageSize(400, 300));

    final surface = tester.getSize(surfaceFinder);
    final scale = surface.width / 400 < surface.height / 300
        ? surface.width / 400
        : surface.height / 300;

    await drag(tester, const Offset(100, 60));

    final region = controller.selectedRegion!;
    // O gesto só começa depois de vencer a folga do toque, então a largura
    // medida é um pouco menor que o deslocamento pedido.
    expect(region.width, closeTo(100 / scale, 25 / scale));
    expect(region.height, closeTo(60 / scale, 25 / scale));
    expect(find.textContaining('Região marcada:'), findsOneWidget);
    expect(find.textContaining('(na imagem)'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar'));
    await tester.pump();
    expect(find.text('Desenhe um padrão sobre a imagem'), findsOneWidget);

    // Limpar também pode ser desfeito.
    await tester.tap(find.byTooltip('Desfazer'));
    await tester.pump();
    expect(find.textContaining('Região marcada:'), findsOneWidget);

    await tester.tap(find.byTooltip('Desfazer'));
    await tester.pump();
    expect(find.text('Desenhe um padrão sobre a imagem'), findsOneWidget);
  });

  testWidgets('troca de ferramenta desenha retângulo e círculo', (
    tester,
  ) async {
    final controller = await pumpDrawingPage(tester);

    await tester.tap(find.byTooltip('Retângulo'));
    await tester.pump();
    expect(controller.tool, DrawingTool.rectangle);
    await drag(tester, const Offset(100, 60));
    expect(controller.pattern!.kind, ShapeKind.rectangle);

    // Um novo desenho substitui o modelo anterior.
    await tester.tap(find.byTooltip('Círculo'));
    await tester.pump();
    expect(controller.tool, DrawingTool.circle);
    await drag(tester, const Offset(40, 0));
    expect(controller.pattern!.kind, ShapeKind.circle);

    await tester.tap(find.byTooltip('Traço livre'));
    await tester.pump();
    expect(controller.tool, DrawingTool.freehand);
  });

  group('mover', () {
    Future<DrawingController> pumpWithRectangle(WidgetTester tester) async {
      final controller = await pumpDrawingPage(tester);
      await tester.tap(find.byTooltip('Retângulo'));
      await tester.pump();
      await drag(tester, const Offset(60, 40));
      await tester.tap(find.byTooltip('Mover'));
      await tester.pump();
      return controller;
    }

    testWidgets('arrastar em qualquer ponto desloca o modelo', (tester) async {
      final controller = await pumpWithRectangle(tester);
      final before = controller.selectedRegion!;

      await drag(tester, const Offset(40, 30));

      final after = controller.selectedRegion!;
      expect(after.width, closeTo(before.width, 1e-9));
      expect(after.height, closeTo(before.height, 1e-9));
      expect(after.left, greaterThan(before.left));
      expect(after.top, greaterThan(before.top));

      controller.undo();
      expect(controller.selectedRegion, before);
    });

    testWidgets('sem modelo, arrastar não faz nada', (tester) async {
      final controller = await pumpDrawingPage(tester);
      await tester.tap(find.byTooltip('Mover'));
      await tester.pump();

      await drag(tester, const Offset(40, 30));

      expect(controller.pattern, isNull);
    });

    testWidgets('segundo dedo durante o movimento mantém o modelo onde ficou', (
      tester,
    ) async {
      final controller = await pumpWithRectangle(tester);
      final before = controller.selectedRegion!;
      final center = tester.getCenter(surfaceFinder);

      final first = await tester.startGesture(center);
      for (var i = 0; i < 4; i++) {
        await first.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      final moved = controller.selectedRegion!;
      expect(moved.left, greaterThan(before.left));

      final second = await tester.startGesture(
        center + const Offset(0, 100),
        pointer: 2,
      );
      await first.moveBy(const Offset(5, 0));
      await tester.pump();
      await second.moveBy(const Offset(0, 5));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pump();

      expect(controller.pattern, isNotNull);
      expect(controller.selectedRegion!.left, greaterThanOrEqualTo(moved.left));
      controller.undo();
      expect(controller.selectedRegion, before);
    });
  });

  group('zoom', () {
    testWidgets('pinça com dois dedos aproxima sem desenhar', (tester) async {
      final controller = await pumpDrawingPage(tester);

      await pinchOut(tester);

      expect(controller.viewTransform.zoom, greaterThan(1));
      expect(controller.pattern, isNull);
    });

    testWidgets('botões aproximam, afastam e ajustam à tela', (tester) async {
      final controller = await pumpDrawingPage(tester);

      await tester.tap(find.byTooltip('Aproximar'));
      await tester.pump();
      final zoomedIn = controller.viewTransform.zoom;
      expect(zoomedIn, greaterThan(1));

      await tester.tap(find.byTooltip('Aproximar'));
      await tester.pump();
      expect(controller.viewTransform.zoom, greaterThan(zoomedIn));

      await tester.tap(find.byTooltip('Afastar'));
      await tester.pump();
      expect(controller.viewTransform.zoom, closeTo(zoomedIn, 1e-9));

      await tester.tap(find.byTooltip('Ajustar à tela'));
      await tester.pump();
      expect(controller.viewTransform.zoom, 1);
    });

    testWidgets('com zoom, a região continua em pixels da imagem', (
      tester,
    ) async {
      final controller = await pumpDrawingPage(tester);
      final surface = tester.getSize(surfaceFinder);
      final fitScale = surface.width / 400 < surface.height / 300
          ? surface.width / 400
          : surface.height / 300;

      await tester.tap(find.byTooltip('Aproximar'));
      await tester.tap(find.byTooltip('Aproximar'));
      await tester.pump();
      final zoom = controller.viewTransform.zoom;

      await drag(tester, const Offset(100, 60));

      final region = controller.selectedRegion!;
      final expectedWidth = 100 / (fitScale * zoom);
      expect(region.width, closeTo(expectedWidth, 25 / (fitScale * zoom)));
      expect(region.width, lessThan(100 / fitScale));
    });

    testWidgets('segundo dedo durante o desenho descarta o traço', (
      tester,
    ) async {
      final controller = await pumpDrawingPage(tester);
      final center = tester.getCenter(surfaceFinder);

      final first = await tester.startGesture(center);
      for (var i = 0; i < 4; i++) {
        await first.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      expect(controller.pattern, isNotNull);

      final second = await tester.startGesture(
        center + const Offset(0, 100),
        pointer: 2,
      );
      await first.moveBy(const Offset(5, 0));
      await tester.pump();
      await second.moveBy(const Offset(0, 5));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pump();

      expect(controller.pattern, isNull);
    });

    testWidgets('levantar um dedo depois da pinça não inicia um traço', (
      tester,
    ) async {
      final controller = await pumpDrawingPage(tester);
      final center = tester.getCenter(surfaceFinder);
      final first = await tester.startGesture(center - const Offset(20, 0));
      final second = await tester.startGesture(
        center + const Offset(20, 0),
        pointer: 2,
      );
      for (var i = 0; i < 5; i++) {
        await first.moveBy(const Offset(-6, 0));
        await second.moveBy(const Offset(6, 0));
        await tester.pump();
      }

      await second.up();
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await first.moveBy(const Offset(10, 10));
        await tester.pump();
      }
      await first.up();
      await tester.pump();

      expect(controller.pattern, isNull);

      // Um novo toque, depois que todos os dedos saíram, volta a desenhar.
      await drag(tester, const Offset(60, 40));
      expect(controller.pattern, isNotNull);
    });
  });

  group('contagem', () {
    const twoMatches = [
      Region(left: 10, top: 10, right: 50, bottom: 40),
      Region(left: 100, top: 10, right: 140, bottom: 40),
    ];

    Future<DrawingController> pumpWithPattern(
      WidgetTester tester,
      CountingController counting, {
      String tool = 'Retângulo',
    }) async {
      final controller = await pumpDrawingPage(tester, counting: counting);
      await tester.tap(find.byTooltip(tool));
      await tester.pump();
      await drag(tester, const Offset(60, 40));
      return controller;
    }

    Future<void> tapCount(WidgetTester tester) async {
      await tester.tap(find.text('Contar'));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('sem modelo, Contar não faz nada', (tester) async {
      final counter = FakePatternCounter();
      await pumpDrawingPage(tester, counting: CountingController(counter));

      await tapCount(tester);

      expect(counter.calls, 0);
      expect(find.text('Desenhe um padrão sobre a imagem'), findsOneWidget);
    });

    testWidgets('mostra a quantidade encontrada', (tester) async {
      final counter = FakePatternCounter(matches: twoMatches);
      final counting = CountingController(counter);
      await pumpWithPattern(tester, counting);

      await tapCount(tester);

      expect(counter.calls, 1);
      expect(counter.lastImageSize, const ImageSize(400, 300));
      expect(find.text('2 padrões encontrados'), findsOneWidget);
    });

    testWidgets('avisa quando só o próprio modelo foi encontrado', (
      tester,
    ) async {
      final counting = CountingController(
        FakePatternCounter(
          matches: const [Region(left: 0, top: 0, right: 9, bottom: 9)],
        ),
      );
      await pumpWithPattern(tester, counting);

      await tapCount(tester);

      expect(find.text('1 padrão encontrado (só o modelo)'), findsOneWidget);
    });

    testWidgets('funciona com modelo circular', (tester) async {
      final counting = CountingController(
        FakePatternCounter(matches: twoMatches),
      );
      await pumpWithPattern(tester, counting, tool: 'Círculo');

      await tapCount(tester);

      expect(find.text('2 padrões encontrados'), findsOneWidget);
    });

    testWidgets('o controle de semelhança vale na próxima contagem', (
      tester,
    ) async {
      final counter = FakePatternCounter(matches: twoMatches);
      final counting = CountingController(counter);
      await pumpWithPattern(tester, counting);

      await tester.drag(find.byType(Slider), const Offset(-200, 0));
      await tester.pump();
      expect(counting.threshold, lessThan(CountingController.defaultThreshold));

      await tapCount(tester);

      expect(counter.lastThreshold, counting.threshold);
    });

    testWidgets('mostra que está contando enquanto a busca roda', (
      tester,
    ) async {
      final gate = Completer<void>();
      final counting = CountingController(
        FakePatternCounter(matches: twoMatches, gate: gate),
      );
      await pumpWithPattern(tester, counting);

      await tester.tap(find.text('Contar'));
      await tester.pump();

      expect(find.text('Contando…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pump();
      await tester.pump();

      expect(find.text('2 padrões encontrados'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('mostra a mensagem de erro da contagem', (tester) async {
      final counting = CountingController(
        FakePatternCounter(error: ArgumentError('Padrão pequeno demais')),
      );
      await pumpWithPattern(tester, counting);

      await tapCount(tester);

      expect(find.text('Padrão pequeno demais'), findsOneWidget);
    });

    testWidgets('mexer no modelo invalida o resultado', (tester) async {
      final counting = CountingController(
        FakePatternCounter(matches: twoMatches),
      );
      await pumpWithPattern(tester, counting);
      await tapCount(tester);
      expect(find.text('2 padrões encontrados'), findsOneWidget);

      await tester.tap(find.byTooltip('Mover'));
      await tester.pump();
      await drag(tester, const Offset(30, 20));

      expect(find.text('2 padrões encontrados'), findsNothing);
      expect(find.textContaining('Região marcada:'), findsOneWidget);
    });
  });
}
