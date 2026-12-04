import 'package:folio/features/trash/domain/repositories/trash_repository.dart';

/// Cofre: PIN próprio e uma pasta oculta onde as imagens bloqueadas ficam
/// fora da galeria. Reusa [TrashEntry]: `trashPath` é o caminho no cofre.
abstract class VaultRepository {
  Future<bool> hasPin();

  Future<void> setPin(String pin);

  Future<bool> verifyPin(String pin);

  /// Move os arquivos para o cofre e devolve o que foi movido.
  Future<List<TrashEntry>> lock(List<String> paths);

  Future<List<TrashEntry>> list();

  /// Devolve os arquivos ao lugar de origem.
  Future<void> unlock(List<TrashEntry> entries);
}
