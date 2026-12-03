/// Avisos de mudança na biblioteca (exclusão, restauração, favoritas).
///
/// As telas filhas chamam estes callbacks assim que algo muda, enquanto ainda
/// cobrem a tela principal, que se atualiza de forma otimista e invisível.
class LibraryListener {
  const LibraryListener({this.onRemoved, this.onRestored, this.onFavorites});

  final void Function(Iterable<String> paths)? onRemoved;
  final void Function(Iterable<String> paths)? onRestored;
  final void Function(List<String> favoritePaths)? onFavorites;
}
