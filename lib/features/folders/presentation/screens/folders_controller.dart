import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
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

  bool get isInitialLoading => _isLoading.value && !_isRefreshing;

  bool get isPermissionDenied => _failure.value is PermissionDeniedException;

  String get _term => (_query.value ?? '').trim().toLowerCase();

  List<ScanRow> get gridRows {
    final showAlbum = favoritesName.toLowerCase().contains(_term);
    return [if (showAlbum) _favorites.value, ...sortedRows];
  }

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
    _load(force: true);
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

  Future<void> _loadFavorites() async {
    final paths = await _favoritesRepository.list();
    if (_isDisposed) return;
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

  void _onScanProgress(ScanState state) => _scan.value = state;

  void _onScanFinished() => _finishLoading();

  void _onScanFailed(Object error) {
    _failure.value = error;
    _finishLoading();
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
