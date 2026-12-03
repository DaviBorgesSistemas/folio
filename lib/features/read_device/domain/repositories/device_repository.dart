import 'package:folio/features/read_device/domain/entities/scan_models.dart';

/// Contrato de leitura das pastas do aparelho.
abstract class DeviceRepository {
  Stream<ScanState> scanDevice();
}
