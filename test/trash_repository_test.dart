import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';

void main() {
  late Directory root;
  late Directory source;
  late String trashFolder;
  late TrashRepositoryImpl repo;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('folio_trash_test_');
    source = await Directory('${root.path}/origem').create();
    trashFolder = '${root.path}/lixeira';
    repo = TrashRepositoryImpl(
      folder: trashFolder,
      orphanRestoreFolder: '${root.path}/recuperados',
    );
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  Future<String> photo(String name) async {
    final file = File('${source.path}/$name');
    await file.writeAsString('conteudo de $name');
    return file.path;
  }

  File indexFile() => File('$trashFolder/.index.json');

  Future<void> dropBackup() async {
    final backup = File('$trashFolder/.index.json.bak');
    if (backup.existsSync()) await backup.delete();
  }

  test('mover para a lixeira e restaurar devolve o arquivo ao lugar', () async {
    final path = await photo('a.jpg');

    final moved = await repo.moveToTrash([path]);
    expect(moved, hasLength(1));
    expect(File(path).existsSync(), isFalse);
    expect(await repo.list(), hasLength(1));

    await repo.restore(moved);
    expect(File(path).existsSync(), isTrue);
    expect(await repo.list(), isEmpty);
  });

  test('escrever o índice não deixa arquivo temporário para trás', () async {
    await repo.moveToTrash([await photo('a.jpg')]);

    expect(File('$trashFolder/.index.json.tmp').existsSync(), isFalse);
    expect(indexFile().existsSync(), isTrue);
  });

  test('índice corrompido volta do backup sem perder itens', () async {
    final first = await photo('a.jpg');
    final second = await photo('b.jpg');
    await repo.moveToTrash([first]);
    await repo.moveToTrash([second]); // gera o .bak com o estado anterior

    await indexFile().writeAsString('{ isto não é json');

    final entries = await repo.list();
    expect(entries.map((e) => e.originalPath), contains(first));
    // O índice estragado não pode ter virado um índice vazio.
    expect(entries, isNotEmpty);
  });

  test('sem índice nem backup, arquivos órfãos reaparecem na lista', () async {
    final path = await photo('foto.png');
    final moved = await repo.moveToTrash([path]);
    final trashed = File(moved.single.trashPath);

    await indexFile().delete();
    await dropBackup();

    final entries = await repo.list();
    expect(entries, hasLength(1));
    expect(entries.single.trashPath, moved.single.trashPath);
    expect(entries.single.originalPath, endsWith('recuperados/foto.png'));
    expect(trashed.existsSync(), isTrue);
  });

  test('índice corrompido e sem backup é guardado, não sobrescrito', () async {
    final moved = await repo.moveToTrash([await photo('c.jpg')]);
    await dropBackup();
    await indexFile().writeAsString('lixo');

    final entries = await repo.list();

    expect(entries.map((e) => e.trashPath), contains(moved.single.trashPath));
    expect(File('$trashFolder/.index.json.corrupt').existsSync(), isTrue);
    expect(
      await File('$trashFolder/.index.json.corrupt').readAsString(),
      'lixo',
    );
  });

  test('um órfão recuperado pode ser restaurado', () async {
    final moved = await repo.moveToTrash([await photo('d.jpg')]);
    await indexFile().delete();
    await dropBackup();

    final entries = await repo.list();
    await repo.restore(entries);

    expect(File('${root.path}/recuperados/d.jpg').existsSync(), isTrue);
    expect(File(moved.single.trashPath).existsSync(), isFalse);
  });

  test(
    'importar de outra pasta mantém origem e não passa pelo original',
    () async {
      final legacy = TrashRepositoryImpl(
        folder: '${root.path}/cofre_antigo',
        orphanRestoreFolder: '${root.path}/recuperados',
      );
      final path = await photo('segredo.jpg');
      // Já existe outro arquivo no caminho original: um restore renomearia para
      // "segredo (1).jpg" e a migração antiga moveria o arquivo errado.
      final locked = await legacy.moveToTrash([path]);
      final impostor = File(path)..writeAsStringSync('outro arquivo');

      final count = await repo.importFrom(legacy);

      expect(count, 1);
      expect(impostor.readAsStringSync(), 'outro arquivo');
      final entries = await repo.list();
      expect(entries, hasLength(1));
      expect(entries.single.originalPath, path);
      expect(
        File(entries.single.trashPath).readAsStringSync(),
        contains('segredo'),
      );
      expect(File(locked.single.trashPath).existsSync(), isFalse);
      expect(await legacy.list(), isEmpty);
    },
  );

  test('importar de uma pasta vazia não faz nada', () async {
    final legacy = TrashRepositoryImpl(folder: '${root.path}/nao_existe');

    expect(await repo.importFrom(legacy), 0);
    expect(await repo.list(), isEmpty);
  });

  test('apagar para sempre remove o arquivo e o item do índice', () async {
    final moved = await repo.moveToTrash([await photo('e.jpg')]);

    await repo.deleteForever(moved);

    expect(File(moved.single.trashPath).existsSync(), isFalse);
    expect(await repo.list(), isEmpty);
  });

  test('purgeOlderThan apaga só o que passou da retenção', () async {
    final old = await photo('velha.jpg');
    final fresh = await photo('nova.jpg');
    final movedOld = (await repo.moveToTrash([old])).single;
    await repo.moveToTrash([fresh]);

    // Zero de retenção apaga tudo que já está lá; 1 dia não apaga nada.
    expect(await repo.purgeOlderThan(const Duration(days: 1)), 0);
    expect((await repo.list()).length, 2);

    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(await repo.purgeOlderThan(Duration.zero), 2);
    expect(await repo.list(), isEmpty);
    expect(File(movedOld.trashPath).existsSync(), isFalse);
  });
}
