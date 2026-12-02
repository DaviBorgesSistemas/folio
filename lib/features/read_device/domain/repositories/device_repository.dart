import 'package:folio/features/read_device/domain/entities/scan_models.dart';

/// Contrato de leitura das pastas do aparelho.
abstract class DeviceRepository {
  /// Lê o armazenamento emitindo o progresso. Termina com erro se não houver
  /// acesso aos arquivos.
  Stream<ScanState> scanDevice();
}
