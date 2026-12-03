import 'package:folio/features/read_device/domain/entities/scan_models.dart';

abstract class DeviceRepository {
  Stream<ScanState> scanDevice({bool force = false});
}
