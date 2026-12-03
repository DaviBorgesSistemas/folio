import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';

class ScanDevice {
  const ScanDevice(this._repository);

  final DeviceRepository _repository;

  Stream<ScanState> call({bool force = false}) =>
      _repository.scanDevice(force: force);
}
