import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';

void main() {
  late Directory root;
  late String source;
  late String dest;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('folio_ops_test_');
    source = (await Directory('${root.path}/origem').create()).path;
    dest = '${root.path}/destino';
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  Future<String> photo(String name, [String content = 'conteudo']) async {
    await File('$source/$name').writeAsString(content);
    return '$source/$name';
  }

  test('mover leva o arquivo e some da origem', () async {
    final path = await photo('a.jpg');

    final target = await moveImage(path, dest);

    expect(File(path).existsSync(), isFalse);
    expect(File(target).readAsStringSync(), 'conteudo');
  });

  test('mover com nome já usado cria "(1)" e não sobrescreve', () async {
    await Directory(dest).create();
    File('$dest/a.jpg').writeAsStringSync('ja estava aqui');
    final path = await photo('a.jpg', 'novo');

    final target = await moveImage(path, dest);

    expect(target, endsWith('a (1).jpg'));
    expect(File('$dest/a.jpg').readAsStringSync(), 'ja estava aqui');
    expect(File(target).readAsStringSync(), 'novo');
  });

  test('copiar mantém a origem', () async {
    final path = await photo('b.jpg');

    final target = await copyImage(path, dest);

    expect(File(path).existsSync(), isTrue);
    expect(File(target).readAsStringSync(), 'conteudo');
  });

  test(
    'copiar o mesmo arquivo ao mesmo tempo gera caminhos diferentes',
    () async {
      final path = await photo('c.jpg');

      final results = await Future.wait([
        copyImage(path, dest),
        copyImage(path, dest),
        copyImage(path, dest),
      ]);

      expect(results.toSet(), hasLength(3));
      for (final target in results) {
        expect(File(target).readAsStringSync(), 'conteudo');
      }
    },
  );

  test(
    'mover arquivo que não existe falha e não deixa lixo no destino',
    () async {
      await expectLater(
        moveImage('$source/nao_existe.jpg', dest),
        throwsA(anything),
      );

      expect(Directory(dest).listSync(), isEmpty);
    },
  );

  test(
    'copiar arquivo que não existe não deixa arquivo vazio no destino',
    () async {
      await expectLater(
        copyImage('$source/nao_existe.jpg', dest),
        throwsA(anything),
      );

      expect(Directory(dest).listSync(), isEmpty);
    },
  );

  test('renomear devolve null se o nome já existe', () async {
    final path = await photo('e.jpg');
    await photo('f.jpg');

    expect(await renameImage(path, 'f.jpg'), isNull);
    expect(File(path).existsSync(), isTrue);
  });

  test('isValidFileName rejeita nomes perigosos', () {
    for (final bad in ['', '  ', '.', '..', 'a/b', r'a\b', '../x', 'a\x00b']) {
      expect(isValidFileName(bad), isFalse, reason: bad);
    }
    expect(isValidFileName('a' * 256), isFalse);
    expect(isValidFileName('foto 1.jpg'), isTrue);
  });

  test('renameImage lança ArgumentError para nome inválido', () async {
    final path = await photo('a.jpg');
    expect(() => renameImage(path, '../fora.jpg'), throwsArgumentError);
    expect(File(path).existsSync(), isTrue);
  });
}
