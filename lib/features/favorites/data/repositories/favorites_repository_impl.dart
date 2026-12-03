import 'dart:io';

import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  static const _key = 'favorite_paths';

  @override
  Future<List<String>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_key) ?? const [];
    final existing = <String>[];
    for (final path in stored) {
      if (await File(path).exists()) existing.add(path);
    }
    if (existing.length != stored.length) {
      await prefs.setStringList(_key, existing);
    }
    return existing;
  }

  @override
  Future<void> add(String path) async {
    final paths = await list();
    if (paths.contains(path)) return;
    await _save([...paths, path]);
  }

  @override
  Future<void> remove(String path) async {
    final paths = await list();
    if (!paths.remove(path)) return;
    await _save(paths);
  }

  @override
  Future<bool> toggle(String path) async {
    if (await isFavorite(path)) {
      await remove(path);
      return false;
    }
    await add(path);
    return true;
  }

  @override
  Future<bool> isFavorite(String path) async {
    final paths = await list();
    return paths.contains(path);
  }

  Future<void> _save(List<String> paths) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, paths);
  }
}
