import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FoldersController {
  FoldersController(this._scanDevice, this._favoritesRepository) {
    _load();
    _loadCreatedAlbums();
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
  final _sort = ValueNotifier(const SortOption(SortBy.size, ascending: false));
  final _query = ValueNotifier<String?>(null);
  static const _createdAlbumsKey = 'created_albums';

  /// Álbuns criados no app: o scanner só lista pastas com imagens, então os
  /// vazios ficam guardados aqui até ganharem a primeira.
  final _createdAlbums = ValueNotifier<List<String>>(const []);
  final _columns = ValueNotifier(2);
  final _isList = ValueNotifier(false);
  StreamSubscription<ScanState>? _scanSubscription;

  ValueListenable<int> get columns => _columns;
  ValueListenable<bool> get isList => _isList;
  void toggleList() => _isList.value = !_isList.value;
  ValueListenable<List<String>> get createdAlbums => _createdAlbums;
  void setColumns(int value) => _columns.value = value;

  ValueListenable<ScanState> get scan => _scan;
  ValueListenable<ScanRow> get favorites => _favorites;
  ValueListenable<bool> get isLoading => _isLoading;
  ValueListenable<Object?> get failure => _failure;
  ValueListenable<SortOption> get sort => _sort;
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
    ..._emptyAlbums(),
  ];

  Iterable<ScanRow> _emptyAlbums() sync* {
    final scanned = {for (final row in _scan.value.rows) row.path};
    for (final path in _createdAlbums.value) {
      if (scanned.contains(path) || !Directory(path).existsSync()) continue;
      yield ScanRow(
        name: path.substring(path.lastIndexOf('/') + 1),
        path: path,
        count: 0,
        isDone: true,
      );
    }
  }

  Future<void> _loadCreatedAlbums() async {
    final prefs = await SharedPreferences.getInstance();
    if (_isDisposed) return;
    _createdAlbums.value = prefs.getStringList(_createdAlbumsKey) ?? const [];
  }

  /// Registra um álbum recém-criado (ainda sem imagens) para aparecer na grade.
  Future<void> addCreatedAlbum(String path) async {
    final prefs = await SharedPreferences.getInstance();
    if (_isDisposed) return;
    final paths = [..._createdAlbums.value.where((p) => p != path), path];
    _createdAlbums.value = paths;
    await prefs.setStringList(_createdAlbumsKey, paths);
  }

  List<ScanRow> get sortedRows {
    final term = _term;
    final rows =
        _scan.value.rows
            .where((row) => row.isDone && row.name.toLowerCase().contains(term))
            .toList()
          ..addAll(
            _emptyAlbums().where((r) => r.name.toLowerCase().contains(term)),
          );
    final sort = _sort.value;
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    int compare(ScanRow a, ScanRow b) => switch (sort.by) {
      // Tamanho = quantidade de imagens (o scanner não soma bytes).
      SortBy.size => a.count.compareTo(b.count),
      SortBy.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      // O Android não expõe criação de pasta: usa a última modificação.
      SortBy.created ||
      SortBy.modified => (a.modified ?? epoch).compareTo(b.modified ?? epoch),
    };
    rows.sort((a, b) => sort.ascending ? compare(a, b) : compare(b, a));
    return rows;
  }

  void setSort(SortOption option) => _sort.value = option;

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
    _sort.dispose();
    _query.dispose();
    _columns.dispose();
    _isList.dispose();
    _createdAlbums.dispose();
  }
}
