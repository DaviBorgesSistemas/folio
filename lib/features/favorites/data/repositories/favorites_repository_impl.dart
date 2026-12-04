import 'dart:io';

import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  static const _key = 'favorite_paths';

  Future<List<String>> _stored() async {
    final prefs = await SharedPreferences.getInstance();
    return [...?prefs.getStringList(_key)];
  }

  /// Confere o disco uma vez (em paralelo) e grava a lista podada. É a única
  /// leitura que toca o sistema de arquivos; as demais usam a lista salva.
  @override
  Future<List<String>> list() async {
    final stored = await _stored();
    final alive = await Future.wait([
      for (final path in stored) File(path).exists(),
    ]);
    final existing = [
      for (var i = 0; i < stored.length; i++)
        if (alive[i]) stored[i],
    ];
    if (existing.length != stored.length) await _save(existing);
    return existing;
  }

  @override
  Future<void> add(String path) async {
    final paths = await _stored();
    if (paths.contains(path)) return;
    await _save([...paths, path]);
  }

  @override
  Future<void> remove(String path) async {
    final paths = await _stored();
    if (!paths.remove(path)) return;
    await _save(paths);
  }

  @override
  Future<bool> toggle(String path) async {
    final paths = await _stored();
    if (paths.remove(path)) {
      await _save(paths);
      return false;
    }
    await _save([...paths, path]);
    return true;
  }

  @override
  Future<bool> isFavorite(String path) async =>
      (await _stored()).contains(path);

  Future<void> _save(List<String> paths) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, paths);
  }
}
