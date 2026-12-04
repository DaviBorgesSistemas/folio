import 'package:folio/features/read_device/domain/entities/scan_models.dart';

abstract class DeviceRepository {
  /// Varre o aparelho e emite o progresso como [ScanState].
  ///
  /// Quem se inscreve depois recebe o último estado e continua dali, sem
  /// iniciar outra varredura. Com [force] verdadeiro, refaz a varredura se a
  /// anterior já terminou. Sem a permissão de arquivos, o stream termina com
  /// `PermissionDeniedException`.
  Stream<ScanState> scanDevice({bool force = false});
}
