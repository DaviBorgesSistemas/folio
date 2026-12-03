import 'package:flutter/foundation.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';

class PermissionAccessController {
  PermissionAccessController(this._repository) {
    refresh();
  }

  final PermissionRepository _repository;

  final ValueNotifier<bool> granted = ValueNotifier(false);

  Future<void> refresh() async {
    granted.value = await _repository.isGranted();
  }

  Future<void> requestPermission() async {
    await _repository.request();
    await refresh();
  }

  void dispose() => granted.dispose();
}
