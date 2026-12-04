/// Um arquivo na lixeira (ou no cofre): onde está agora, de onde veio e quando
/// foi movido.
class TrashEntry {
  const TrashEntry({
    required this.trashPath,
    required this.originalPath,
    required this.deletedAt,
  });

  final String trashPath;
  final String originalPath;
  final DateTime deletedAt;

  String get folderName {
    final parts = originalPath.split(RegExp(r'[\/]'));
    return parts.length >= 2 ? parts[parts.length - 2] : '';
  }
}

/// Quanto tempo um item fica na lixeira antes de ser apagado sozinho.
const trashRetention = Duration(days: 30);

/// Lixeira própria do app. Ver `docs/adr/0003-lixeira-propria.md`.
abstract class TrashRepository {
  /// Move os arquivos para a lixeira e devolve o que foi movido.
  Future<List<TrashEntry>> moveToTrash(List<String> paths);

  Future<List<TrashEntry>> list();

  /// Devolve os arquivos ao lugar de origem.
  Future<void> restore(List<TrashEntry> entries);

  /// Apaga para sempre.
  Future<void> deleteForever(List<TrashEntry> entries);

  /// Apaga o que está na lixeira há mais de [age]. Devolve quantos itens saíram.
  Future<int> purgeOlderThan(Duration age);
}
