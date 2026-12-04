import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/core/utils/media_type.dart';
import 'package:folio/features/folder_images/domain/entities/sort_option.dart';

void main() {
  group('formatCount', () {
    test('separa milhares com ponto', () {
      expect(formatCount(0), '0');
      expect(formatCount(999), '999');
      expect(formatCount(1000), '1.000');
      expect(formatCount(12345), '12.345');
      expect(formatCount(1234567), '1.234.567');
    });
  });

  group('pluralize', () {
    test('singular só para 1', () {
      expect(pluralize(1, 'foto', 'fotos'), 'foto');
      expect(pluralize(0, 'foto', 'fotos'), 'fotos');
      expect(pluralize(2, 'foto', 'fotos'), 'fotos');
    });
  });

  group('media_type', () {
    test('reconhece imagens sem diferenciar maiúsculas', () {
      for (final p in ['a.jpg', 'b.JPEG', 'c.PnG', 'd.webp', 'e.heic']) {
        expect(isImagePath(p), isTrue, reason: p);
        expect(isVideoPath(p), isFalse, reason: p);
        expect(isMediaPath(p), isTrue, reason: p);
      }
    });

    test('reconhece vídeos', () {
      for (final p in ['a.mp4', 'b.MKV', 'c.3gp', 'd.webm']) {
        expect(isVideoPath(p), isTrue, reason: p);
        expect(isImagePath(p), isFalse, reason: p);
        expect(isMediaPath(p), isTrue, reason: p);
      }
    });

    test('ignora o que não é mídia', () {
      for (final p in ['a.txt', 'semextensao', 'jpg', '', '/x/.nomedia']) {
        expect(isMediaPath(p), isFalse, reason: p);
      }
    });

    test('usa só a última extensão', () {
      expect(isImagePath('/a/b.mp4/foto.jpg'), isTrue);
      expect(isMediaPath('foto.jpg.bak'), isFalse);
    });
  });

  group('SortBy', () {
    test('tem rótulo em português para cada critério', () {
      expect(SortBy.values.map((e) => e.label), [
        'Data de criação',
        'Nome',
        'Tamanho',
        'Última modificação',
      ]);
    });

    test('SortOption guarda critério e direção', () {
      const o = SortOption(SortBy.size, ascending: false);
      expect(o.by, SortBy.size);
      expect(o.ascending, isFalse);
    });
  });
}
