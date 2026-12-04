import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';
import 'package:folio/features/vault/data/vault_repository_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late String legacyPath;
  late String vaultPath;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('folio_vault_test_');
    legacyPath = '${root.path}/legado';
    vaultPath = '${root.path}/cofre';
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  VaultRepositoryImpl vault() =>
      VaultRepositoryImpl(vaultFolder: vaultPath, legacyFolder: legacyPath);

  Future<File> legacyLockedPhoto(String name) async {
    final source = await Directory('${root.path}/origem').create();
    final file = File('${source.path}/$name')
      ..writeAsStringSync('conteudo de $name');
    final legacy = TrashRepositoryImpl(folder: legacyPath);
    final moved = await legacy.moveToTrash([file.path]);
    return File(moved.single.trashPath);
  }

  test('sem pasta legada, o Cofre começa vazio', () async {
    expect(await vault().list(), isEmpty);
  });

  test('migra o que estava na pasta antiga para o Cofre privado', () async {
    final old = await legacyLockedPhoto('a.jpg');

    final entries = await vault().list();

    expect(entries, hasLength(1));
    expect(entries.single.trashPath, startsWith(vaultPath));
    expect(
      File(entries.single.trashPath).readAsStringSync(),
      'conteudo de a.jpg',
    );
    expect(old.existsSync(), isFalse);
    expect(await TrashRepositoryImpl(folder: legacyPath).list(), isEmpty);
  });

  test('a migração preserva o caminho original para desbloquear', () async {
    await legacyLockedPhoto('b.jpg');

    final entries = await vault().list();

    expect(entries.single.originalPath, endsWith('b.jpg'));
    expect(entries.single.originalPath, contains('origem'));
  });

  test('bloquear e desbloquear devolve a foto ao lugar', () async {
    final source = await Directory('${root.path}/origem').create();
    final file = File('${source.path}/c.jpg')..writeAsStringSync('c');
    final repo = vault();

    final locked = await repo.lock([file.path]);
    expect(file.existsSync(), isFalse);
    expect(await repo.list(), hasLength(1));

    await repo.unlock(locked);
    expect(file.existsSync(), isTrue);
    expect(await repo.list(), isEmpty);
  });

  test('migrar duas vezes não duplica itens', () async {
    await legacyLockedPhoto('d.jpg');

    await vault().list();
    final again = await VaultRepositoryImpl(
      vaultFolder: vaultPath,
      legacyFolder: legacyPath,
    ).list();

    expect(again, hasLength(1));
  });
}
