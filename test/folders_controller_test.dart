import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/folder_search_field.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';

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
    ScanRow(name: 'Camera', path: '/b', count: 30, isDone: true),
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

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _FakeDeviceRepository repository;
  late _FakeFavoritesRepository favorites;
  late FoldersController controller;

  setUp(() async {
    repository = _FakeDeviceRepository();
    favorites = _FakeFavoritesRepository()
      ..paths = ['/1', '/2', '/3', '/4', '/5'];
    controller = FoldersController(ScanDevice(repository), favorites);
    await _settle();
  });

  tearDown(() => controller.dispose());

  test('sorts by image count by default and ignores unfinished rows', () {
    expect(_names(controller), ['Camera', 'Downloads', 'WhatsApp']);
  });

  test('sorts A-Z', () {
    controller.setFilter(FoldersFilter.az);
    expect(_names(controller), ['Camera', 'Downloads', 'WhatsApp']);
  });

  test('filters by name ignoring case and restores on close', () {
    controller.openSearch();
    controller.setQuery('  WHATS');
    expect(_names(controller), ['WhatsApp']);
    controller.closeSearch();
    expect(_names(controller), hasLength(3));
  });

  test('favorites album is always first and uses the 4 latest as cover', () {
    for (final filter in FoldersFilter.values) {
      controller.setFilter(filter);
      expect(_gridNames(controller).first, 'Favoritas');
    }
    final album = controller.gridRows.first;
    expect(album.covers, ['/5', '/4', '/3', '/2']);
    expect(album.count, 5);
    expect(album.isFavorites, isTrue);
  });

  test('favorites album only appears in search when the name matches', () {
    controller.openSearch();
    controller.setQuery('whats');
    expect(_gridNames(controller), ['WhatsApp']);
    controller.setQuery('favo');
    expect(_gridNames(controller), ['Favoritas']);
  });

  test('reload refreshes favorites', () async {
    favorites.paths = ['/9'];

    controller.reload();
    await _settle();

    expect(controller.favorites.value.count, 1);
    expect(controller.favorites.value.covers, ['/9']);
  });

  test(
    'reload shows loading, forces a new scan and keeps filter and search',
    () async {
      controller.setFilter(FoldersFilter.az);
      controller.openSearch();
      repository.rows = const [
        ScanRow(name: 'Novas', path: '/n', count: 5, isDone: true),
      ];

      controller.reload();

      expect(controller.isLoading.value, isTrue);
      expect(repository.forceCalls, [false, true]);
      await _settle();
      expect(controller.isLoading.value, isFalse);
      expect(controller.filter.value, FoldersFilter.az);
      expect(controller.query.value, '');
      expect(_names(controller), ['Novas']);
    },
  );

  test(
    'refresh waits for the scan, keeps the grid and forces a new scan',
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

  test('refresh reuses the scan already running', () async {
    final first = controller.refresh();
    final second = controller.refresh();

    await Future.wait([first, second]);

    expect(repository.forceCalls, [false, true]);
  });

  test('refresh completes when the scan fails', () async {
    repository.failure = const PermissionDeniedException();

    await controller.refresh();

    expect(controller.isLoading.value, isFalse);
    expect(controller.isPermissionDenied, isTrue);
  });

  test('reload is ignored while a scan is already running', () {
    controller.reload();
    controller.reload();

    expect(repository.forceCalls, [false, true]);
  });

  test(
    'permission failure on reload stops loading and exposes the error',
    () async {
      repository.failure = const PermissionDeniedException();

      controller.reload();
      await _settle();

      expect(controller.isLoading.value, isFalse);
      expect(controller.isPermissionDenied, isTrue);
    },
  );

  testWidgets('search field clears text and then closes the search', (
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
