import 'package:flutter/material.dart';

import 'features/counting/data/opencv_pattern_counter.dart';
import 'features/counting/presentation/counting_controller.dart';
import 'features/drawing/data/gallery_image_selector.dart';
import 'features/drawing/presentation/drawing_controller.dart';
import 'features/drawing/presentation/drawing_page.dart';

void main() {
  runApp(
    PatternCountApp(
      controller: DrawingController(GalleryImageSelector()),
      countingController: CountingController(const OpenCvPatternCounter()),
    ),
  );
}

class PatternCountApp extends StatelessWidget {
  const PatternCountApp({
    super.key,
    required this.controller,
    required this.countingController,
  });

  final DrawingController controller;
  final CountingController countingController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pattern Count',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: DrawingPage(
        controller: controller,
        countingController: countingController,
      ),
    );
  }
}
