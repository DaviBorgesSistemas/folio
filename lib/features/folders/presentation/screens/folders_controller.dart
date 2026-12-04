import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';

enum FoldersFilter { moreImages, az, recent }

class FoldersController {
  FoldersController(this._scanDevice, this._favoritesRepository) {
    _load();
  }

  static const favoritesName = 'Favoritas';
  static const _favoritesCoverCount = 4;

  final ScanDevice _scanDevice;
  final FavoritesRepository _favoritesRepository;
  final _favorites = ValueNotifier(_buildFavorites(const []));
  var _isDisposed = false;
  var _isRefreshing = false;
  var _isDirty = false;
  var _favoritePaths = <String>[];
  ScanState? _pendingScan;
  late Completer<void> _loadDone;
  final _scan = ValueNotifier(ScanState.preparing);
  final _isLoading = ValueNotifier(true);
  final _failure = ValueNotifier<Object?>(null);
  final _filter = ValueNotifier(FoldersFilter.moreImages);
  final _query = ValueNotifier<String?>(null);
  StreamSubscription<ScanState>? _scanSubscription;

  ValueListenable<ScanState> get scan => _scan;
  ValueListenable<ScanRow> get favorites => _favorites;
  ValueListenable<bool> get isLoading => _isLoading;
  ValueListenable<Object?> get failure => _failure;
  ValueListenable<FoldersFilter> get filter => _filter;
  ValueListenable<String?> get query => _query;

  /// Callbacks que as telas filhas usam para avisar mudanças.
  LibraryListener get listener => LibraryListener(
    onRemoved: _applyRemoved,
    onRestored: _applyRestored,
    onFavorites: _applyFavorites,
  );

  bool get isInitialLoading => _isLoading.value && !_isRefreshing;

  bool get isPermissionDenied => _failure.value is PermissionDeniedException;

  String get _term => (_query.value ?? '').trim().toLowerCase();

  List<ScanRow> get gridRows {
    final showAlbum = favoritesName.toLowerCase().contains(_term);
    return [if (showAlbum) _favorites.value, ...sortedRows];
  }

  /// Pastas reais do aparelho (sem filtro de busca), para copiar/mover.
  List<ScanRow> get destinations => [
    for (final row in _scan.value.rows)
      if (row.isDone) row,
  ];

  List<ScanRow> get sortedRows {
    final term = _term;
    final rows = _scan.value.rows
        .where((row) => row.isDone && row.name.toLowerCase().contains(term))
        .toList();
    switch (_filter.value) {
      case FoldersFilter.moreImages:
        rows.sort((a, b) => b.count.compareTo(a.count));
      case FoldersFilter.az:
        rows.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case FoldersFilter.recent:
        final epoch = DateTime.fromMillisecondsSinceEpoch(0);
        rows.sort(
          (a, b) => (b.modified ?? epoch).compareTo(a.modified ?? epoch),
        );
    }
    return rows;
  }

  void setFilter(FoldersFilter newFilter) => _filter.value = newFilter;

  void openSearch() => _query.value = '';

  void closeSearch() => _query.value = null;

  void setQuery(String text) => _query.value = text;

  void reload() {
    if (_isLoading.value) return;
    _isRefreshing = true;
    _load(force: true);
  }

  /// Ao voltar de uma tela filha: se algo mudou, confere com o aparelho em
  /// segundo plano. Nada é mostrado até a varredura terminar.
  void reconcile() {
    if (!_isDirty) return;
    _isDirty = false;
    refresh();
  }

  Future<void> refresh() {
    if (!_isLoading.value) {
      _isRefreshing = true;
      _load(force: true);
    }
    return _loadDone.future;
  }

  void _load({bool force = false}) {
    _loadDone = Completer<void>();
    _pendingScan = null;
    _loadFavorites();
    _scanSubscription?.cancel();
    _failure.value = null;
    _isLoading.value = true;
    _scanSubscription = _scanDevice(force: force).listen(
      _onScanProgress,
      onDone: _onScanFinished,
      onError: _onScanFailed,
      cancelOnError: true,
    );
  }

  /// Atualiza só as Favoritas (capas e contagem), sem reler o aparelho.
  Future<void> refreshFavorites() => _loadFavorites();

  Future<void> _loadFavorites() async {
    final paths = await _favoritesRepository.list();
    if (_isDisposed) return;
    _favoritePaths = paths;
    _favorites.value = _buildFavorites(paths);
  }

  static ScanRow _buildFavorites(List<String> paths) => ScanRow(
    name: favoritesName,
    path: 'favorites',
    count: paths.length,
    isDone: true,
    covers: paths.reversed.take(_favoritesCoverCount).toList(),
    isFavorites: true,
  );

  // Em atualização silenciosa os estados parciais ficam guardados: a grade só
  // muda uma vez, no fim, para não piscar nem reordenar.
  void _onScanProgress(ScanState state) {
    if (_isRefreshing) {
      _pendingScan = state;
    } else {
      _scan.value = state;
    }
  }

  void _onScanFinished() {
    final pending = _pendingScan;
    if (pending != null) _scan.value = pending;
    _finishLoading();
  }

  void _onScanFailed(Object error) {
    _failure.value = error;
    _finishLoading();
  }

  static String _parent(String path) {
    final cut = path.lastIndexOf(RegExp(r'[\\/]'));
    return cut < 0 ? '' : path.substring(0, cut);
  }

  Map<String, List<String>> _byFolder(Iterable<String> paths) {
    final map = <String, List<String>>{};
    for (final path in paths) {
      map.putIfAbsent(_parent(path), () => []).add(path);
    }
    return map;
  }

  void _applyRemoved(Iterable<String> paths) {
    final gone = paths.toSet();
    if (gone.isEmpty) return;
    _isDirty = true;
    final byFolder = _byFolder(gone);
    final state = _scan.value;
    final rows = [
      for (final row in state.rows)
        if (byFolder[row.path] case final removed?)
          row.copyWith(
            count: (row.count - removed.length).clamp(0, row.count),
            covers: row.covers.where((c) => !gone.contains(c)).toList(),
          )
        else
          row,
    ];
    _scan.value = ScanState(
      found: (state.found - gone.length).clamp(0, state.found),
      progress: state.progress,
      rows: rows,
    );
    _applyFavorites(_favoritePaths.where((p) => !gone.contains(p)).toList());
  }

  void _applyRestored(Iterable<String> paths) {
    final back = paths.toList();
    if (back.isEmpty) return;
    _isDirty = true;
    final byFolder = _byFolder(back);
    final state = _scan.value;
    final rows = [
      for (final row in state.rows)
        if (byFolder[row.path] case final added?)
          row.copyWith(count: row.count + added.length)
        else
          row,
    ];
    _scan.value = ScanState(
      found: state.found + back.length,
      progress: state.progress,
      rows: rows,
    );
  }

  void _applyFavorites(List<String> paths) {
    _isDirty = true;
    _favoritePaths = paths;
    _favorites.value = _buildFavorites(paths);
  }

  void _finishLoading() {
    _isRefreshing = false;
    _isLoading.value = false;
    _loadDone.complete();
  }

  void dispose() {
    _isDisposed = true;
    if (!_loadDone.isCompleted) _loadDone.complete();
    _scanSubscription?.cancel();
    _scan.dispose();
    _favorites.dispose();
    _isLoading.dispose();
    _failure.dispose();
    _filter.dispose();
    _query.dispose();
  }
}
