import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/editor/data/edit_pipeline.dart';

/// Aplica a matriz 4x5 a um pixel RGBA (0..255).
List<double> _apply(ColorMatrix m, List<double> p) => [
  for (var r = 0; r < 4; r++)
    m[r * 5] * p[0] +
        m[r * 5 + 1] * p[1] +
        m[r * 5 + 2] * p[2] +
        m[r * 5 + 3] * p[3] +
        m[r * 5 + 4],
];

void main() {
  const px = [100.0, 150.0, 200.0, 255.0];

  group('matrizes de cor', () {
    test('identidade não muda o pixel', () {
      expect(_apply(identityMatrix, px), px);
    });

    test('saturação 0 vira cinza e 1 não muda', () {
      final g = _apply(saturationMatrix(0), px);
      expect(g[0], closeTo(g[1], 1e-9));
      expect(g[1], closeTo(g[2], 1e-9));
      final same = _apply(saturationMatrix(1), px);
      for (var i = 0; i < 4; i++) {
        expect(same[i], closeTo(px[i], 1e-9));
      }
    });

    test('brilho soma o deslocamento e preserva o alfa', () {
      final r = _apply(brightnessMatrix(20), px);
      expect(r, [120, 170, 220, 255]);
    });

    test('contraste 1 não muda; 0 leva tudo ao cinza médio', () {
      expect(_apply(contrastMatrix(1), px), px);
      final flat = _apply(contrastMatrix(0), px);
      expect(flat.take(3), everyElement(128));
    });

    test('calor aumenta vermelho e reduz azul; frio faz o contrário', () {
      final warm = _apply(warmthMatrix(1), px);
      expect(warm[0], greaterThan(px[0]));
      expect(warm[2], lessThan(px[2]));
      final cold = _apply(warmthMatrix(-1), px);
      expect(cold[0], lessThan(px[0]));
      expect(cold[2], greaterThan(px[2]));
    });

    test('chain aplica a primeira e depois a segunda', () {
      final m = chain(brightnessMatrix(10), contrastMatrix(0));
      // contraste 0 apaga o efeito do brilho: tudo vira 128.
      expect(_apply(m, px).take(3), everyElement(128));
      final m2 = chain(contrastMatrix(0), brightnessMatrix(10));
      expect(_apply(m2, px).take(3), everyElement(138));
    });

    test('chain com identidade é neutra', () {
      final m = chain(identityMatrix, saturationMatrix(0.5));
      final expected = saturationMatrix(0.5);
      for (var i = 0; i < 20; i++) {
        expect(m[i], closeTo(expected[i], 1e-9));
      }
    });
  });

  group('editFilters', () {
    test('o primeiro é o Original e todas as matrizes têm 20 valores', () {
      expect(editFilters.first.label, 'Original');
      expect(editFilters.first.matrix, identityMatrix);
      for (final f in editFilters) {
        expect(f.matrix, hasLength(20), reason: f.label);
      }
      final labels = editFilters.map((f) => f.label).toSet();
      expect(labels.length, editFilters.length, reason: 'rótulos únicos');
    });

    test('P&B deixa o pixel cinza', () {
      final bw = editFilters.firstWhere((f) => f.label == 'P&B');
      final r = _apply(bw.matrix, px);
      expect(r[0], closeTo(r[1], 1e-9));
      expect(r[1], closeTo(r[2], 1e-9));
    });
  });

  group('Adjustments', () {
    test('padrão é neutro e usa matriz de identidade', () {
      const a = Adjustments();
      expect(a.isDefault, isTrue);
      final r = _apply(a.matrix, px);
      for (var i = 0; i < 4; i++) {
        expect(r[i], closeTo(px[i], 1e-9));
      }
    });

    test('copyWith muda só o campo pedido', () {
      final a = const Adjustments().copyWith(contrast: 40);
      expect(a.contrast, 40);
      expect(a.brightness, 0);
      expect(a.isDefault, isFalse);
    });

    test('brilho positivo clareia', () {
      final r = _apply(const Adjustments(brightness: 100).matrix, px);
      expect(r[0], greaterThan(px[0]));
    });
  });

  group('Stroke e TextItem', () {
    test('Stroke começa sem pontos', () {
      final s = Stroke(const Color(0xFFFF0000), 0.02);
      expect(s.points, isEmpty);
      s.points.add(const Offset(0.1, 0.2));
      expect(s.points, hasLength(1));
    });

    test('TextItem nasce no centro', () {
      final t = TextItem(
        text: 'oi',
        color: const Color(0xFF000000),
        size: 0.05,
      );
      expect(t.position, const Offset(0.5, 0.5));
    });
  });
}
