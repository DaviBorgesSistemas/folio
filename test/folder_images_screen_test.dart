import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/presentation/screens/folder_images_screen.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';

// Usa o álbum Favoritas: é o único que a tela monta com leitura síncrona, sem
// depender de disco de verdade dentro do relógio falso do teste.
void main() {
  setUpAll(loadAppFonts);

  late Directory dir;
  late List<String> paths;
  late FakeFavorites favorites;
  late FakeTrash trash;
  late List<String> removed;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('folio_screen_');
    paths = [
      for (final name in ['praia', 'serra', 'cidade'])
        (File(
          '${dir.path}/$name.jpg',
        )..writeAsBytesSync([1])).path.replaceAll(r'\', '/'),
    ];
    favorites = FakeFavorites(paths);
    trash = FakeTrash();
    removed = [];
    getIt
      ..registerSingleton<AppSettings>(await AppSettings.load())
      ..registerSingleton<FavoritesRepository>(favorites)
      ..registerSingleton<TrashRepository>(trash);
  });

  tearDown(() async {
    await getIt.reset();
    dir.deleteSync(recursive: true);
  });

  Future<void> open(WidgetTester tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      themedApp(
        FolderImagesScreen(
          const ScanRow(
            name: 'Favoritas',
            path: 'favorites',
            count: 3,
            isDone: true,
            isFavorites: true,
          ),
          listener: LibraryListener(onRemoved: removed.addAll),
        ),
      ),
    );
    await advance(tester);
  }

  Finder tile(String name) => find.bySemanticsLabel(RegExp('^$name\\.jpg'));

  Future<void> tapAndWait(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await advance(tester);
  }

  Future<void> select(WidgetTester tester, String name) async {
    await tester.longPress(tile(name));
    await advance(tester);
  }

  testWidgets('mostra as imagens e a contagem', (tester) async {
    await open(tester);

    expect(find.text('3 imagens'), findsOneWidget);
    expect(tile('praia'), findsOneWidget);
  });

  testWidgets('puxar para baixo tira o que sumiu do aparelho', (tester) async {
    await open(tester);
    File(paths[0]).deleteSync();

    await tester.fling(tile('serra'), const Offset(0, 400), 1000);
    await advance(tester, 20);

    expect(tile('praia'), findsNothing);
    expect(find.text('2 imagens'), findsOneWidget);
  });

  testWidgets('busca filtra pelo nome', (tester) async {
    await open(tester);

    await tapAndWait(tester, find.byIcon(Icons.search));
    await tester.enterText(find.byType(TextField), 'ser');
    await advance(tester);

    expect(tile('serra'), findsOneWidget);
    expect(tile('praia'), findsNothing);
  });

  testWidgets('excluir tira da grade na hora e avisa a tela anterior', (
    tester,
  ) async {
    await open(tester);

    await select(tester, 'praia');
    await tapAndWait(tester, find.text('Excluir'));
    await tapAndWait(tester, find.text('Mover para a Lixeira'));

    expect(tile('praia'), findsNothing);
    expect(find.text('2 imagens'), findsOneWidget);
    expect(removed, [paths[0]]);
    expect(trash.entries, hasLength(1));
    expect(find.text('Desfazer'), findsOneWidget);
  });

  testWidgets('desfazer traz a imagem de volta', (tester) async {
    await open(tester);

    await select(tester, 'praia');
    await tapAndWait(tester, find.text('Excluir'));
    await tapAndWait(tester, find.text('Mover para a Lixeira'));
    await tapAndWait(tester, find.text('Desfazer'));

    expect(tile('praia'), findsOneWidget);
    expect(trash.entries, isEmpty);
  });

  testWidgets('falha ao excluir avisa e não tira nada da grade', (
    tester,
  ) async {
    await open(tester);
    trash.fails = true;

    await select(tester, 'praia');
    await tapAndWait(tester, find.text('Excluir'));
    await tapAndWait(tester, find.text('Mover para a Lixeira'));

    expect(find.text('Não foi possível excluir'), findsOneWidget);
    expect(tile('praia'), findsOneWidget);
    expect(removed, isEmpty);
  });

  testWidgets('desfavoritar a selecionada grava e sai da seleção', (
    tester,
  ) async {
    await open(tester);

    await select(tester, 'serra');
    await tapAndWait(tester, find.text('Favoritar'));

    expect(favorites.paths, [paths[0], paths[2]]);
    expect(find.text('Removidas das favoritas'), findsOneWidget);
    expect(find.text('1 selecionada'), findsNothing);
  });
}
