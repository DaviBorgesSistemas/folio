/// Critério de ordenação das listas de álbuns e imagens.
enum SortBy {
  created('Data de criação'),
  name('Nome'),
  size('Tamanho'),
  modified('Última modificação');

  const SortBy(this.label);
  final String label;
}

class SortOption {
  const SortOption(this.by, {required this.ascending});

  final SortBy by;
  final bool ascending;
}
