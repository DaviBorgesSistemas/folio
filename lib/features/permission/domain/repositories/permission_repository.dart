/// Permissão de acesso a todos os arquivos (`MANAGE_EXTERNAL_STORAGE`).
abstract class PermissionRepository {
  Future<bool> isGranted();

  /// Abre o pedido do sistema. Para saber o resultado, consulte [isGranted].
  Future<void> request();
}
