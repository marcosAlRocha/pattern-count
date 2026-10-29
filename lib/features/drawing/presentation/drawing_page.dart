import 'dart:io';

import 'package:flutter/material.dart';

import '../../counting/presentation/counting_controller.dart';
import '../domain/entities/drawing_tool.dart';
import '../domain/entities/shape_kind.dart';
import 'drawing_controller.dart';
import 'drawing_surface.dart';

ImageProvider fileImageProvider(String path) => FileImage(File(path));

class DrawingPage extends StatelessWidget {
  const DrawingPage({
    super.key,
    required this.controller,
    required this.countingController,
    this.imageProviderBuilder = fileImageProvider,
  });

  final DrawingController controller;
  final CountingController countingController;
  final ImageProvider Function(String path) imageProviderBuilder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, countingController]),
      builder: (context, _) {
        final imagePath = controller.imagePath;
        final pattern = controller.pattern;
        final imageSize = controller.imageSize;
        final result = countingController.resultFor(imagePath, pattern);
        final canCount =
            imagePath != null &&
            imageSize != null &&
            pattern != null &&
            !countingController.isRunning;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Pattern Count'),
            actions: [
              IconButton(
                tooltip: 'Escolher da galeria',
                icon: const Icon(Icons.photo_library_outlined),
                onPressed: controller.pickImage,
              ),
              IconButton(
                tooltip: 'Desfazer',
                icon: const Icon(Icons.undo),
                onPressed: controller.undo,
              ),
              IconButton(
                tooltip: 'Limpar',
                icon: const Icon(Icons.delete_outline),
                onPressed: controller.clear,
              ),
            ],
          ),
          body: imagePath == null
              ? Center(
                  child: FilledButton.icon(
                    onPressed: controller.pickImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Escolher imagem da galeria'),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: DrawingSurface(
                        controller: controller,
                        imageProvider: imageProviderBuilder(imagePath),
                        matches: result?.matches ?? const [],
                        roundMatches: pattern?.kind == ShapeKind.circle,
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SegmentedButton<DrawingTool>(
                              showSelectedIcon: false,
                              selected: {controller.tool},
                              onSelectionChanged: (selection) =>
                                  controller.selectTool(selection.first),
                              segments: const [
                                ButtonSegment(
                                  value: DrawingTool.freehand,
                                  icon: Icon(Icons.gesture),
                                  tooltip: 'Traço livre',
                                ),
                                ButtonSegment(
                                  value: DrawingTool.rectangle,
                                  icon: Icon(Icons.crop_square),
                                  tooltip: 'Retângulo',
                                ),
                                ButtonSegment(
                                  value: DrawingTool.circle,
                                  icon: Icon(Icons.circle_outlined),
                                  tooltip: 'Círculo',
                                ),
                                ButtonSegment(
                                  value: DrawingTool.move,
                                  icon: Icon(Icons.open_with),
                                  tooltip: 'Mover',
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Slider(
                                    min: CountingController.minThreshold,
                                    max: CountingController.maxThreshold,
                                    value: countingController.threshold,
                                    label:
                                        'Semelhança mínima: '
                                        '${(countingController.threshold * 100).round()}%',
                                    onChanged: countingController.setThreshold,
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: canCount
                                      ? () => countingController.count(
                                          imagePath: imagePath,
                                          imageSize: imageSize,
                                          pattern: pattern,
                                        )
                                      : null,
                                  icon: countingController.isRunning
                                      ? const SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.pin_outlined),
                                  label: const Text('Contar'),
                                ),
                              ],
                            ),
                            Text(
                              _statusText(
                                countingController,
                                result?.count,
                                controller,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  String _statusText(
    CountingController counting,
    int? count,
    DrawingController drawing,
  ) {
    if (counting.isRunning) return 'Contando…';
    if (counting.status == CountingStatus.failed) {
      return counting.errorMessage ?? 'Não foi possível contar';
    }
    if (count != null) {
      return count == 1
          ? '1 padrão encontrado (só o modelo)'
          : '$count padrões encontrados';
    }
    final region = drawing.selectedRegion;
    if (region == null) return 'Desenhe um padrão sobre a imagem';
    return 'Região marcada: '
        '${region.width.round()} x ${region.height.round()} px (na imagem)';
  }
}
