/// Contrato de acesso aos arquivos do aparelho.
/// A presentation e o domain só conhecem esta interface; quem fala com o
/// sistema (permission_handler) é a implementação em `data/`.
abstract class PermissionRepository {
  /// O app já tem "Acesso a todos os arquivos"?
  Future<bool> isGranted();

  /// Pede o acesso ao usuário (abre as configurações do sistema).
  Future<void> request();
}
