import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionRepositoryImpl implements PermissionRepository {
  @override
  Future<bool> isGranted() => Permission.manageExternalStorage.isGranted;

  @override
  Future<void> request() async {
    await Permission.manageExternalStorage.request();
  }
}
