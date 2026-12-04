/// Favoritos, identificados pelo caminho do arquivo.
abstract class FavoritesRepository {
  /// Caminhos favoritos que ainda existem. Os que sumiram do disco são
  /// removidos da lista salva.
  Future<List<String>> list();

  /// Marca como favorito. Não faz nada se já for.
  Future<void> add(String path);

  /// Desmarca. Não faz nada se não for favorito.
  Future<void> remove(String path);

  /// Inverte o estado e devolve o novo: `true` se agora é favorito.
  Future<bool> toggle(String path);

  Future<bool> isFavorite(String path);
}
