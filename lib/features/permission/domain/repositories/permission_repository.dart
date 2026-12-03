abstract class PermissionRepository {
  Future<bool> isGranted();

  Future<void> request();
}
