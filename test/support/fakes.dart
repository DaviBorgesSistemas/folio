import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';

class FakeFavorites implements FavoritesRepository {
  FakeFavorites([List<String> initial = const []]) : paths = [...initial];

  final List<String> paths;

  @override
  Future<List<String>> list() async => [...paths];

  @override
  Future<void> add(String path) async {
    if (!paths.contains(path)) paths.add(path);
  }

  @override
  Future<void> remove(String path) async => paths.remove(path);

  @override
  Future<bool> toggle(String path) async {
    if (paths.remove(path)) return false;
    paths.add(path);
    return true;
  }

  @override
  Future<bool> isFavorite(String path) async => paths.contains(path);
}

/// Lixeira em memória: não mexe em arquivo nenhum.
class FakeTrash implements TrashRepository {
  FakeTrash([List<TrashEntry> initial = const []]) : entries = [...initial];

  final List<TrashEntry> entries;

  /// Quando ligado, toda operação que altera falha.
  var fails = false;

  void _check() {
    if (fails) throw StateError('falha simulada');
  }

  static TrashEntry entry(String original) => TrashEntry(
    trashPath: '/lixeira/${original.split('/').last}',
    originalPath: original,
    deletedAt: DateTime(2026),
  );

  @override
  Future<List<TrashEntry>> moveToTrash(List<String> paths) async {
    _check();
    final moved = [for (final path in paths) entry(path)];
    entries.addAll(moved);
    return moved;
  }

  @override
  Future<List<TrashEntry>> list() async => [...entries];

  @override
  Future<void> restore(List<TrashEntry> chosen) async => _drop(chosen);

  @override
  Future<void> deleteForever(List<TrashEntry> chosen) async => _drop(chosen);

  void _drop(List<TrashEntry> chosen) {
    _check();
    final gone = {for (final e in chosen) e.trashPath};
    entries.removeWhere((e) => gone.contains(e.trashPath));
  }

  @override
  Future<int> purgeOlderThan(Duration age) async => 0;
}

/// Varredura que devolve sempre as mesmas pastas, ou o erro dado.
class FakeDevice implements DeviceRepository {
  FakeDevice({this.rows = const [], this.failure});

  List<ScanRow> rows;
  Object? failure;
  final forceCalls = <bool>[];

  @override
  Stream<ScanState> scanDevice({bool force = false}) {
    forceCalls.add(force);
    final error = failure;
    return error == null
        ? Stream.value(ScanState(rows: rows))
        : Stream.error(error);
  }
}
