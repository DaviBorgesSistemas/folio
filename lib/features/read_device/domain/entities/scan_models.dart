class ScanRow {
  const ScanRow({
    required this.name,
    required this.path,
    required this.count,
    required this.isDone,
    this.covers = const [],
    this.modified,
    this.isFavorites = false,
  });

  final String name;
  final String path;
  final int count;
  final bool isDone;
  final List<String> covers;
  final DateTime? modified;
  final bool isFavorites;
}

class ScanState {
  const ScanState({
    this.found = 0,
    this.progress = 0,
    this.rows = const [],
    this.isPreparing = false,
  });

  static const preparing = ScanState(isPreparing: true);

  final int found;
  final double progress;
  final List<ScanRow> rows;
  final bool isPreparing;

  int get folderCount => rows.length;
  int get percent => (progress * 100).round();
}
