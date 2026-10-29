// Roda toda a suíte de test/ no dispositivo. Necessário porque o opencv_dart
// compila código nativo também para o computador, o que exige Visual Studio no
// Windows. Uso: flutter test integration_test/all_tests_test.dart -d <id>
import 'package:integration_test/integration_test.dart';

import '../test/features/counting/counting_controller_test.dart'
    as counting_controller;
import '../test/features/counting/match_suppression_test.dart'
    as match_suppression;
import '../test/features/counting/opencv_pattern_counter_test.dart'
    as opencv_counter;
import '../test/features/drawing/domain/contain_mapping_test.dart'
    as contain_mapping;
import '../test/features/drawing/domain/stroke_test.dart' as stroke;
import '../test/features/drawing/domain/view_transform_test.dart'
    as view_transform;
import '../test/features/drawing/presentation/drawing_controller_test.dart'
    as drawing_controller;
import '../test/widget_test.dart' as widgets;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  stroke.main();
  contain_mapping.main();
  view_transform.main();
  drawing_controller.main();
  counting_controller.main();
  match_suppression.main();
  opencv_counter.main();
  widgets.main();
}
