import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/logging/app_log.dart';

void main() {
  test('registra etiqueta e tipo, sem caminhos de arquivo', () {
    AppLog.error(
      'teste',
      const FormatException('falhou em /storage/emulated/0/DCIM/foto.jpg'),
    );
    final line = AppLog.recent.last;
    expect(line, contains('[teste]'));
    expect(line, contains('FormatException'));
    expect(line, isNot(contains('DCIM')));
    expect(line, contains('<caminho>'));
  });

  test('nunca lança, mesmo sem pasta de gravação', () {
    expect(() => AppLog.error('x', 'erro'), returnsNormally);
  });
}
