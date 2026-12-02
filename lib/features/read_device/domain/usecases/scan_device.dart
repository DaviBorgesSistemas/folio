import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';

/// Caso de uso: ler o aparelho e acompanhar o progresso.
class ScanDevice {
  const ScanDevice(this._repository);

  final DeviceRepository _repository;

  Stream<ScanState> call() => _repository.scanDevice();
}
