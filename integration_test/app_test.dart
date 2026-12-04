// ATENÇÃO: `flutter test integration_test` DESINSTALA o app ao terminar. Isso
// apaga os dados privados dele: PIN, preferências, favoritos e os arquivos do
// COFRE (sem backup, sem como recuperar). Rode só em emulador ou em aparelho de
// teste, nunca no celular de uso com fotos no Cofre. Se for o caso, desbloqueie
// as fotos do Cofre antes.
//
// Testes de integração: rodam no aparelho/emulador Android.
//
//   flutter test integration_test -d <id do aparelho>
//
// Só usam pastas temporárias e SharedPreferences simulado: não tocam nas fotos,
// na Lixeira, no Cofre nem no PIN reais do aparelho.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/app.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('folio_it_');
  });

  tearDown(() async {
    if (root.existsSync()) await root.delete(recursive: true);
  });

  Future<String> photo(String dir, String name) async {
    await Directory(dir).create(recursive: true);
    final file = File('$dir/$name');
    await file.writeAsBytes(List.filled(2048, 7));
    return file.path;
  }

  group('canais nativos (Kotlin)', () {
    testWidgets('media/scan existe e responde', (tester) async {
      const channel = MethodChannel('br.com.dcbsys.folio/media');
      final path = await photo(root.path, 'scan.jpg');
      // Sem MissingPluginException = o handler do MainActivity está registrado.
      await channel.invokeMethod<void>('scan', [path, '${root.path}/nao.jpg']);
      await channel.invokeMethod<void>('scan', <String>[]);
    });

    testWidgets('secure/setSecure liga e desliga FLAG_SECURE', (tester) async {
      const channel = MethodChannel('br.com.dcbsys.folio/secure');
      await channel.invokeMethod<void>('setSecure', true);
      await channel.invokeMethod<void>('setSecure', false);
    });
  });

  group('operações de arquivo no armazenamento real', () {
    testWidgets('mover, copiar e renomear', (tester) async {
      final src = await photo('${root.path}/a', 'x.jpg');
      final dest = '${root.path}/b';

      final copy = await copyImage(src, dest);
      expect(File(copy).existsSync(), isTrue);
      expect(File(src).existsSync(), isTrue);

      final moved = await moveImage(src, dest);
      expect(File(src).existsSync(), isFalse);
      expect(moved, isNot(copy), reason: 'nome ocupado ganha sufixo (1)');
      expect(File(moved).lengthSync(), 2048);

      final renamed = await renameImage(moved, 'novo.jpg');
      expect(renamed, '$dest/novo.jpg');
      expect(File(renamed!).existsSync(), isTrue);

      expect(() => renameImage(renamed, '../fora.jpg'), throwsArgumentError);
      expect(File(renamed).existsSync(), isTrue);
    });

    testWidgets('Lixeira: excluir, restaurar e purgar', (tester) async {
      final trash = TrashRepositoryImpl(
        folder: '${root.path}/lixeira',
        orphanRestoreFolder: '${root.path}/recuperados',
      );
      final a = await photo('${root.path}/orig', 'a.jpg');
      final b = await photo('${root.path}/orig', 'b.jpg');

      final moved = await trash.moveToTrash([a, b]);
      expect(moved, hasLength(2));
      expect(File(a).existsSync(), isFalse);
      expect(await trash.list(), hasLength(2));

      await trash.restore([moved.first]);
      expect(File(moved.first.originalPath).existsSync(), isTrue);
      expect(await trash.list(), hasLength(1));

      expect(await trash.purgeOlderThan(const Duration(days: 30)), 0);
      expect(await trash.purgeOlderThan(Duration.zero), 1);
      expect(await trash.list(), isEmpty);
    });

    testWidgets('Lixeira: índice corrompido não perde os arquivos', (
      tester,
    ) async {
      final folder = '${root.path}/lixeira';
      final trash = TrashRepositoryImpl(
        folder: folder,
        orphanRestoreFolder: '${root.path}/recuperados',
      );
      final a = await photo('${root.path}/orig', 'a.jpg');
      final moved = (await trash.moveToTrash([a])).single;

      await File('$folder/.index.json').writeAsString('{ lixo');
      await File(
        '$folder/.index.json.bak',
      ).delete().catchError((_) => File(''));

      final listed = await trash.list();
      expect(listed, hasLength(1), reason: 'órfão reaparece na lista');
      expect(File(moved.trashPath).existsSync(), isTrue);
    });
  });

  group('app', () {
    testWidgets('abre sem travar e mostra a primeira tela', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await setupLocator();

      await tester.pumpWidget(const FolioApp());
      await tester.pump(const Duration(seconds: 3));

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
