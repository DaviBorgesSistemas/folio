abstract class FavoritesRepository {
  Future<List<String>> list();

  Future<void> add(String path);

  Future<void> remove(String path);

  Future<bool> toggle(String path);

  Future<bool> isFavorite(String path);
}
