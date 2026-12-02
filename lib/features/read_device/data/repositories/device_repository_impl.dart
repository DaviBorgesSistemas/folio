import 'package:folio/features/read_device/data/datasources/device_scanner.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';

class DeviceRepositoryImpl implements DeviceRepository {
  const DeviceRepositoryImpl(this._permissions);

  final PermissionRepository _permissions;

  @override
  Stream<ScanState> scanDevice() async* {
    // Se isto lançar, o Stream termina com erro e a tela mostra o ScanErrorView.
    if (!await _permissions.isGranted()) {
      throw StateError('Sem acesso a todos os arquivos');
    }
    yield* scanStorage();
  }
}
