import 'package:folio/features/trash/domain/repositories/trash_repository.dart';

enum PinStatus {
  /// PIN correto.
  ok,

  /// PIN errado.
  wrong,

  /// Muitas tentativas erradas: o PIN nem foi conferido.
  locked,
}

/// Resultado de [VaultRepository.verifyPin].
class PinCheck {
  const PinCheck(this.status, [this.lockRemaining = Duration.zero]);

  final PinStatus status;

  /// Quanto falta para poder tentar de novo. Só é maior que zero quando
  /// [status] é `locked`, ou `wrong` e esse erro acabou de gerar espera.
  final Duration lockRemaining;

  bool get isOk => status == PinStatus.ok;
}

/// Tamanhos de PIN aceitos (só dígitos). O padrão é o mais curto; PINs maiores
/// são opcionais e aumentam bastante o custo de um ataque de força bruta.
const minPinLength = 4;
const maxPinLength = 8;
const pinLengthOptions = [4, 6, 8];

/// Cofre: PIN próprio e uma pasta no armazenamento privado do app, onde as
/// imagens bloqueadas ficam fora da galeria. Reusa [TrashEntry]: `trashPath`
/// é o caminho no cofre. Ver `docs/adr/0004-cofre-no-armazenamento-privado.md`.
abstract class VaultRepository {
  /// Se já existe um PIN definido.
  Future<bool> hasPin();

  /// Define ou troca o PIN (de [minPinLength] a [maxPinLength] dígitos); lança
  /// [ArgumentError] se for inválido. Só o hash com sal é guardado.
  Future<void> setPin(String pin);

  /// Quantos dígitos tem o PIN atual (4 em PINs criados antes de existir
  /// escolha). O tamanho não é segredo: serve para a tela confirmar sozinha.
  Future<int> pinLength();

  /// Confere o PIN. Erros seguidos geram espera crescente, guardada em disco
  /// (reiniciar o app não zera). Durante a espera o PIN não é conferido e o
  /// resultado é `locked`. Sem PIN definido, devolve `wrong`.
  Future<PinCheck> verifyPin(String pin);

  /// Quanto falta para o fim da espera por tentativas erradas (zero se livre).
  Future<Duration> lockRemaining();

  /// Move os arquivos para o cofre e devolve o que foi movido.
  Future<List<TrashEntry>> lock(List<String> paths);

  Future<List<TrashEntry>> list();

  /// Devolve os arquivos ao lugar de origem.
  Future<void> unlock(List<TrashEntry> entries);
}
