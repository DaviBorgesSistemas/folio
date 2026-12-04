import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/folder_search_field.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFavoritesRepository implements FavoritesRepository {
  var paths = <String>[];

  @override
  Future<List<String>> list() async => paths;

  @override
  Future<void> add(String path) async => paths.add(path);

  @override
  Future<void> remove(String path) async => paths.remove(path);

  @override
  Future<bool> toggle(String path) async => true;

  @override
  Future<bool> isFavorite(String path) async => paths.contains(path);
}

class _FakeDeviceRepository implements DeviceRepository {
  final forceCalls = <bool>[];
  Object? failure;
  var rows = const [
    ScanRow(name: 'WhatsApp', path: '/a', count: 10, isDone: true),
    ScanRow(
      name: 'Camera',
      path: '/b',
      count: 30,
      isDone: true,
      covers: ['/b/1.jpg', '/b/2.jpg'],
    ),
    ScanRow(name: 'Downloads', path: '/c', count: 20, isDone: true),
    ScanRow(name: 'Pending', path: '/d', count: 99, isDone: false),
  ];

  @override
  Stream<ScanState> scanDevice({bool force = false}) {
    forceCalls.add(force);
    final error = failure;
    if (error != null) return Stream.error(error);
    return Stream.value(ScanState(rows: rows));
  }
}

List<String> _gridNames(FoldersController controller) =>
    controller.gridRows.map((row) => row.name).toList();

List<String> _names(FoldersController controller) =>
    controller.sortedRows.map((row) => row.name).toList();

ScanRow _row(FoldersController controller, String name) =>
    controller.scan.value.rows.firstWhere((row) => row.name == name);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _FakeDeviceRepository repository;
  late _FakeFavoritesRepository favorites;
  late FoldersController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository = _FakeDeviceRepository();
    favorites = _FakeFavoritesRepository()
      ..paths = ['/1', '/2', '/3', '/4', '/5'];
    controller = FoldersController(ScanDevice(repository), favorites);
    await _settle();
  });

  tearDown(() => controller.dispose());

  group('ordenação e busca', () {
    test('por padrão ordena por quantidade e ignora pastas não prontas', () {
      expect(_names(controller), ['Camera', 'Downloads', 'WhatsApp']);
    });

    test('ordena por nome, crescente e decrescente', () {
      controller.setSort(const SortOption(SortBy.name, ascending: true));
      expect(_names(controller), ['Camera', 'Downloads', 'WhatsApp']);

      controller.setSort(const SortOption(SortBy.name, ascending: false));
      expect(_names(controller), ['WhatsApp', 'Downloads', 'Camera']);
    });

    test('busca ignora maiúsculas e espaços e restaura ao fechar', () {
      controller.openSearch();
      controller.setQuery('  WHATS');
      expect(_names(controller), ['WhatsApp']);

      controller.closeSearch();
      expect(_names(controller), hasLength(3));
    });

    test('Favoritas é sempre a primeira e usa as 4 mais recentes de capa', () {
      for (final by in SortBy.values) {
        controller.setSort(SortOption(by, ascending: true));
        expect(_gridNames(controller).first, 'Favoritas');
      }
      final album = controller.gridRows.first;
      expect(album.covers, ['/5', '/4', '/3', '/2']);
      expect(album.count, 5);
      expect(album.isFavorites, isTrue);
    });

    test('Favoritas só aparece na busca se o nome combinar', () {
      controller.openSearch();
      controller.setQuery('whats');
      expect(_gridNames(controller), ['WhatsApp']);

      controller.setQuery('favo');
      expect(_gridNames(controller), ['Favoritas']);
    });
  });

  group('recarregar', () {
    test('reload atualiza as Favoritas', () async {
      favorites.paths = ['/9'];

      controller.reload();
      await _settle();

      expect(controller.favorites.value.count, 1);
      expect(controller.favorites.value.covers, ['/9']);
    });

    test(
      'reload mostra carregando, força nova varredura e mantém a ordem',
      () async {
        const byName = SortOption(SortBy.name, ascending: true);
        controller.setSort(byName);
        repository.rows = const [
          ScanRow(name: 'Novas', path: '/n', count: 5, isDone: true),
        ];

        controller.reload();

        expect(controller.isLoading.value, isTrue);
        expect(repository.forceCalls, [false, true]);
        await _settle();
        expect(controller.isLoading.value, isFalse);
        expect(controller.sort.value, same(byName));
        expect(_names(controller), ['Novas']);
      },
    );

    test(
      'refresh espera a varredura, mantém a grade e força nova leitura',
      () async {
        var finished = false;

        final done = controller.refresh().then((_) => finished = true);

        expect(controller.isLoading.value, isTrue);
        expect(controller.isInitialLoading, isFalse);
        expect(finished, isFalse);
        await done;
        expect(controller.isLoading.value, isFalse);
        expect(repository.forceCalls, [false, true]);
      },
    );

    test('refresh reaproveita a varredura em andamento', () async {
      final first = controller.refresh();
      final second = controller.refresh();

      await Future.wait([first, second]);

      expect(repository.forceCalls, [false, true]);
    });

    test('reload é ignorado enquanto já há varredura', () {
      controller.reload();
      controller.reload();

      expect(repository.forceCalls, [false, true]);
    });

    test('refresh termina quando a varredura falha', () async {
      repository.failure = const PermissionDeniedException();

      await controller.refresh();

      expect(controller.isLoading.value, isFalse);
      expect(controller.isPermissionDenied, isTrue);
    });

    test(
      'falta de permissão no reload para o carregamento e expõe o erro',
      () async {
        repository.failure = const PermissionDeniedException();

        controller.reload();
        await _settle();

        expect(controller.isLoading.value, isFalse);
        expect(controller.isPermissionDenied, isTrue);
      },
    );
  });

  group('mudanças vindas das telas filhas', () {
    test('remover imagens desconta da contagem, das capas e das favoritas', () {
      favorites.paths = ['/b/1.jpg', '/x'];
      controller.refreshFavorites();

      return _settle().then((_) {
        controller.listener.onRemoved!(['/b/1.jpg']);

        final camera = _row(controller, 'Camera');
        expect(camera.count, 29);
        expect(camera.covers, ['/b/2.jpg']);
        expect(controller.favorites.value.count, 1);
        expect(controller.favorites.value.covers, ['/x']);
      });
    });

    test('a contagem nunca fica negativa', () {
      controller.listener.onRemoved!([
        for (var i = 0; i < 50; i++) '/c/$i.jpg',
      ]);

      expect(_row(controller, 'Downloads').count, 0);
    });

    test('restaurar imagens soma na pasta de origem', () {
      controller.listener.onRestored!(['/a/x.jpg', '/a/y.jpg']);

      expect(_row(controller, 'WhatsApp').count, 12);
    });

    test('reconcile só relê o aparelho se algo mudou', () async {
      controller.reconcile();
      expect(repository.forceCalls, [false]);

      controller.listener.onRestored!(['/a/x.jpg']);
      controller.reconcile();
      await _settle();

      expect(repository.forceCalls, [false, true]);
    });
  });

  group('álbuns criados', () {
    test(
      'um álbum vazio aparece como destino enquanto a pasta existe',
      () async {
        final dir = await Directory.systemTemp.createTemp('folio_album_');
        addTearDown(() => dir.delete(recursive: true));
        final path = '${dir.path}/Viagem'.replaceAll(r'\', '/');
        await Directory(path).create();

        await controller.addCreatedAlbum(path);

        expect(controller.createdAlbums.value, [path]);
        expect(controller.destinations.map((r) => r.name), contains('Viagem'));
        expect(_names(controller), contains('Viagem'));
      },
    );

    test('álbum cuja pasta sumiu não aparece', () async {
      await controller.addCreatedAlbum('/nao/existe/Fantasma');

      expect(
        controller.destinations.map((r) => r.name),
        isNot(contains('Fantasma')),
      );
    });

    test('o álbum criado é guardado em disco', () async {
      await controller.addCreatedAlbum('/x/Um');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('created_albums'), ['/x/Um']);
    });
  });

  testWidgets('o campo de busca limpa o texto e, depois, fecha a busca', (
    tester,
  ) async {
    controller.openSearch();
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: FolderSearchField(controller))),
    );

    await tester.enterText(find.byType(TextField), 'cam');
    expect(controller.query.value, 'cam');

    await tester.tap(find.byIcon(Icons.close));
    expect(controller.query.value, '');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );

    await tester.tap(find.byIcon(Icons.close));
    expect(controller.query.value, isNull);
  });
}
