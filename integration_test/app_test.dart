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
// Se o emulador fechar sozinho (segmentation fault) no fluxo pela interface,
// acrescente --no-enable-impeller.
//
// Usam pastas temporárias, SharedPreferences simulado e, no fluxo pela
// interface, uma varredura falsa: não tocam nas fotos,
// na Lixeira, no Cofre nem no PIN reais do aparelho.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/app.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';
import 'package:folio/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';
import 'package:folio/features/vault/data/vault_repository_impl.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:image/image.dart' as img;
import 'dart:async';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/fakes.dart';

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

  group('Cofre e PIN com o código real no aparelho', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('PIN com 100 mil voltas: salva, confere e recusa o errado', (
      tester,
    ) async {
      final vault = VaultRepositoryImpl(
        vaultFolder: '${root.path}/cofre',
        legacyFolder: '${root.path}/nao_existe',
      );
      expect(await vault.hasPin(), isFalse);

      final watch = Stopwatch()..start();
      await vault.setPin('2580');
      expect(await vault.hasPin(), isTrue);
      expect((await vault.verifyPin('2580')).isOk, isTrue);
      watch.stop();
      // O hash é lento de propósito, mas não pode travar o uso.
      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));

      final wrong = await vault.verifyPin('0000');
      expect(wrong.isOk, isFalse);
    });

    testWidgets('bloquear leva a foto ao Cofre e desbloquear devolve', (
      tester,
    ) async {
      final vault = VaultRepositoryImpl(
        vaultFolder: '${root.path}/cofre',
        legacyFolder: '${root.path}/nao_existe',
      );
      final path = await photo('${root.path}/galeria', 'segredo.jpg');

      final locked = await vault.lock([path]);
      expect(locked, hasLength(1));
      expect(File(path).existsSync(), isFalse);
      expect(await vault.list(), hasLength(1));
      expect(File(locked.single.trashPath).existsSync(), isTrue);

      await vault.unlock(locked);
      expect(File(path).existsSync(), isTrue);
      expect(await vault.list(), isEmpty);
    });
  });

  group('recursos novos', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('favoritos: alternar não depende do arquivo existir', (
      tester,
    ) async {
      final repo = FavoritesRepositoryImpl();
      final path = await photo('${root.path}/f', 'a.jpg');
      expect(await repo.toggle(path), isTrue);
      File(path).deleteSync();
      expect(await repo.isFavorite(path), isTrue);
      expect(await repo.list(), isEmpty, reason: 'list() poda o que sumiu');
    });

    testWidgets('log local grava o erro sem caminhos de arquivo', (
      tester,
    ) async {
      AppLog.error('integracao', const FormatException('em /a/b/c.jpg'));
      final file = await AppLog.exportFile();
      expect(file, isNotNull);
      final text = file!.readAsStringSync();
      expect(text, contains('[integracao]'));
      expect(text, isNot(contains('/a/b/c.jpg')));
    });

    testWidgets('miniatura de foto vai para o disco em JPEG', (tester) async {
      final jpg = File('${root.path}/grande.jpg')
        ..writeAsBytesSync(
          img.encodeJpg(
            img.Image(width: 1200, height: 800)
              ..clear(img.ColorRgb8(30, 120, 200)),
          ),
        );
      final thumbs = Directory('${Directory.systemTemp.path}/folio_thumbs');
      if (thumbs.existsSync()) thumbs.deleteSync(recursive: true);

      final done = Completer<void>();
      mediaImage(jpg.path, cacheWidth: 200)
          .resolve(ImageConfiguration.empty)
          .addListener(
            ImageStreamListener(
              (_, _) => done.complete(),
              onError: (e, _) => done.completeError(e),
            ),
          );
      await done.future.timeout(const Duration(seconds: 30));
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final files = thumbs.listSync().whereType<File>().toList();
      expect(files, isNotEmpty);
      expect(files.every((f) => f.path.endsWith('.jpg')), isTrue);
      expect(files.first.lengthSync(), lessThan(jpg.lengthSync()));
    });

    testWidgets('limpeza do cache de miniaturas respeita o limite', (
      tester,
    ) async {
      final dir = Directory('${root.path}/cache')..createSync();
      for (var i = 0; i < 4; i++) {
        File('${dir.path}/t$i.jpg')
          ..writeAsBytesSync(List.filled(400, 1))
          ..setLastModifiedSync(
            DateTime.now().subtract(Duration(minutes: 10 - i)),
          );
      }
      await trimThumbnailCache(maxBytes: 1000, dir: dir);
      final left = dir.listSync().length;
      expect(left, lessThan(4));
      expect(
        File('${dir.path}/t3.jpg').existsSync(),
        isTrue,
        reason: 'a mais nova fica',
      );
    });
  });

  group('fluxo pela interface', () {
    // Varredura falsa (não lê as fotos do aparelho); arquivos, Lixeira e
    // favoritos são os reais, dentro da pasta temporária.
    setUp(() => getIt.reset());
    tearDown(() => getIt.reset());

    Future<void> waitFor(WidgetTester tester, Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
      // Deixa a transição terminar antes de tocar.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await waitFor(tester, finder);
      await tester.tap(finder.last);
      await tester.pump();
    }

    testWidgets('splash, álbum, excluir, desfazer e restaurar da Lixeira', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final album = '${root.path}/Viagem';
      await Directory(album).create();
      final jpg = img.encodeJpg(img.Image(width: 64, height: 64));
      final praia = File('$album/praia.jpg')..writeAsBytesSync(jpg);
      File('$album/serra.jpg').writeAsBytesSync(jpg);

      final onboarding = OnboardingRepositoryImpl();
      await onboarding.complete();
      final trash = TrashRepositoryImpl(
        folder: '${root.path}/lixeira',
        orphanRestoreFolder: '${root.path}/recuperados',
      );
      getIt
        ..registerSingleton<AppSettings>(await AppSettings.load())
        ..registerSingleton<OnboardingRepository>(onboarding)
        ..registerSingleton<FavoritesRepository>(FavoritesRepositoryImpl())
        ..registerSingleton<TrashRepository>(trash)
        ..registerSingleton<ScanDevice>(
          ScanDevice(
            FakeDevice(
              rows: [
                ScanRow(name: 'Viagem', path: album, count: 2, isDone: true),
              ],
            ),
          ),
        );

      final praiaTile = find.bySemanticsLabel(RegExp(r'^praia\.jpg'));
      Future<void> deletePraia() async {
        await waitFor(tester, praiaTile);
        await tester.longPress(praiaTile);
        await tap(tester, find.text('Excluir'));
        await tap(tester, find.text('Mover para a Lixeira'));
        await waitFor(tester, find.text('Desfazer'));
        expect(praiaTile, findsNothing);
        expect(praia.existsSync(), isFalse);
      }

      await tester.pumpWidget(const FolioApp());
      await waitFor(tester, find.byType(FoldersScreen));
      await tap(tester, find.text('Viagem'));

      await deletePraia();
      await tap(tester, find.text('Desfazer'));
      await waitFor(tester, praiaTile);
      expect(praia.existsSync(), isTrue);

      await deletePraia();
      await tap(tester, find.byType(BackButton));
      await tap(tester, find.byTooltip('Lixeira'));
      await waitFor(tester, find.text('1 imagem · apagadas após 30 dias'));
      await tester.tap(find.byType(Image).last);
      await tap(tester, find.text('Restaurar'));
      await waitFor(tester, find.text('A lixeira está vazia'));

      expect(praia.existsSync(), isTrue);
      expect(tester.takeException(), isNull);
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
