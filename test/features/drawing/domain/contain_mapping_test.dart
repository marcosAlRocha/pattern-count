import 'package:flutter_test/flutter_test.dart';
import 'package:pattern_count/features/drawing/domain/entities/contain_mapping.dart';
import 'package:pattern_count/features/drawing/domain/entities/image_size.dart';
import 'package:pattern_count/features/drawing/domain/entities/stroke_point.dart';

void main() {
  group(
    'imagem mais larga que a proporção da área (faixas em cima e embaixo)',
    () {
      // Imagem 1000x500 em área 500x500: escala 0,5, imagem exibida 500x250,
      // com 125 de faixa vazia acima e abaixo.
      final mapping = ContainMapping(
        image: const ImageSize(1000, 500),
        viewWidth: 500,
        viewHeight: 500,
      );

      test('calcula escala e deslocamentos', () {
        expect(mapping.scale, 0.5);
        expect(mapping.offsetX, 0);
        expect(mapping.offsetY, 125);
      });

      test('converte um ponto da tela para pixels da imagem', () {
        expect(
          mapping.toImagePoint(const StrokePoint(250, 250)),
          const StrokePoint(500, 250),
        );
      });

      test('converte de volta da imagem para a tela', () {
        expect(
          mapping.toViewPoint(const StrokePoint(500, 250)),
          const StrokePoint(250, 250),
        );
      });

      test('pontos nas faixas vazias vão para a borda da imagem', () {
        expect(
          mapping.toImagePoint(const StrokePoint(-20, 10)),
          const StrokePoint(0, 0),
        );
        expect(
          mapping.toImagePoint(const StrokePoint(900, 490)),
          const StrokePoint(1000, 500),
        );
      });
    },
  );

  group('imagem mais alta que a proporção da área (faixas nas laterais)', () {
    // Imagem 400x300 em área 800x800: escala 2, imagem exibida 800x600.
    final mapping = ContainMapping(
      image: const ImageSize(400, 300),
      viewWidth: 800,
      viewHeight: 800,
    );

    test('calcula escala e deslocamentos', () {
      expect(mapping.scale, 2);
      expect(mapping.offsetX, 0);
      expect(mapping.offsetY, 100);
    });

    test('ida e volta devolve o mesmo ponto', () {
      const original = StrokePoint(123, 77);

      final back = mapping.toImagePoint(mapping.toViewPoint(original));

      expect(back, original);
    });
  });

  test('imagem estreita na área larga centraliza na horizontal', () {
    final mapping = ContainMapping(
      image: const ImageSize(100, 200),
      viewWidth: 400,
      viewHeight: 200,
    );

    expect(mapping.scale, 1);
    expect(mapping.offsetX, 150);
    expect(mapping.offsetY, 0);
  });

  test('ImageSize compara por valor', () {
    expect(const ImageSize(1, 2), const ImageSize(1, 2));
    expect(const ImageSize(1, 2).hashCode, const ImageSize(1, 2).hashCode);
    expect(const ImageSize(1, 2) == const ImageSize(2, 1), isFalse);
  });
}
