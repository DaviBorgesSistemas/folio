import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:folio/features/vault/data/pin_security.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VaultRepositoryImpl implements VaultRepository {
  // Versão antiga: pasta oculta no armazenamento compartilhado.
  static const defaultLegacyFolder = '/storage/emulated/0/.FolioVault';

  TrashRepositoryImpl? _cached;

  /// Os arquivos ficam no armazenamento privado do app: nenhum outro app (nem
  /// gerenciador de arquivos) enxerga. Desinstalar o app apaga o Cofre.
  Future<TrashRepositoryImpl> _repo() async {
    final cached = _cached;
    if (cached != null) return cached;
    final folder =
        _vaultFolder ??
        '${(await getApplicationSupportDirectory()).path}/vault';
    final repo = TrashRepositoryImpl(folder: folder);
    _cached = repo;
    await _migrateLegacy(repo);
    return repo;
  }

  /// Traz para o armazenamento privado o que foi bloqueado na versão antiga.
  Future<void> _migrateLegacy(TrashRepositoryImpl repo) async {
    if (!await Directory(_legacyFolder).exists()) return;
    final legacy = TrashRepositoryImpl(folder: _legacyFolder);
    // Move direto da pasta antiga para a nova: o arquivo não volta à galeria
    // nem é renomeado no caminho.
    if (await repo.importFrom(legacy) > 0) await _forgetInMediaStore();
  }

  /// Mover o arquivo não avisa o Android: a galeria do sistema e outros apps
  /// ainda listariam a imagem antiga. Limpa do MediaStore o que não existe.
  Future<void> _forgetInMediaStore() async {
    try {
      await PhotoManager.editor.android.removeAllNoExistsAsset();
    } catch (_) {}
  }

  static const _pinHashKey = 'vault_pin_hash';
  static const _pinSaltKey = 'vault_pin_salt';
  // Sem esta chave o PIN está no formato antigo (SHA-256 de `sal:pin`).
  static const _pinIterationsKey = 'vault_pin_iterations';
  static const _pinLengthKey = 'vault_pin_length';
  static const _failuresKey = 'vault_pin_failures';
  static const _lockedUntilKey = 'vault_pin_locked_until';

  /// Voltas do PBKDF2 em PINs novos. Para testes, aceita menos.
  static const defaultPinIterations = 100000;

  final int _iterations;
  final DateTime Function() _now;
  final String? _vaultFolder;
  final String _legacyFolder;

  /// [vaultFolder] e [legacyFolder] existem para os testes; no app usam-se o
  /// armazenamento privado e a pasta antiga.
  VaultRepositoryImpl({
    int pinIterations = defaultPinIterations,
    DateTime Function()? now,
    String? vaultFolder,
    String legacyFolder = defaultLegacyFolder,
  }) : _iterations = pinIterations,
       _now = now ?? DateTime.now,
       _vaultFolder = vaultFolder,
       _legacyFolder = legacyFolder;

  /// Formato antigo: um SHA-256 só, que um aparelho comum testa aos milhões
  /// por segundo. Só é lido para migrar.
  String _legacyHash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  /// Deriva o hash em outra isolate: são muitas voltas e não podem travar a tela.
  Future<String> _derive(String salt, String pin, int iterations) =>
      Isolate.run(
        () => base64Url.encode(
          pbkdf2Sha256(utf8.encode(pin), utf8.encode(salt), iterations),
        ),
      );

  @override
  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinHashKey) != null;
  }

  @override
  Future<int> pinLength() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_pinLengthKey) ?? minPinLength;
  }

  @override
  Future<void> setPin(String pin) async {
    if (pin.length < minPinLength ||
        pin.length > maxPinLength ||
        !RegExp(r'^\d+$').hasMatch(pin)) {
      throw ArgumentError.value(
        pin.length,
        'pin',
        'O PIN deve ter de $minPinLength a $maxPinLength dígitos',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final random = Random.secure();
    final salt = base64Url.encode([
      for (var i = 0; i < 16; i++) random.nextInt(256),
    ]);
    final hash = await _derive(salt, pin, _iterations);
    await prefs.setString(_pinSaltKey, salt);
    await prefs.setString(_pinHashKey, hash);
    await prefs.setInt(_pinIterationsKey, _iterations);
    await prefs.setInt(_pinLengthKey, pin.length);
    await _clearFailures(prefs);
  }

  Future<void> _clearFailures(SharedPreferences prefs) async {
    await prefs.remove(_failuresKey);
    await prefs.remove(_lockedUntilKey);
  }

  /// Espera que falta, limitada ao máximo: se o relógio do aparelho for
  /// atrasado de propósito, a espera não passa do teto.
  Duration _remaining(SharedPreferences prefs) {
    final until = prefs.getInt(_lockedUntilKey);
    if (until == null) return Duration.zero;
    final left = Duration(milliseconds: until - _now().millisecondsSinceEpoch);
    if (left <= Duration.zero) return Duration.zero;
    return left > pinMaxLock ? pinMaxLock : left;
  }

  @override
  Future<Duration> lockRemaining() async =>
      _remaining(await SharedPreferences.getInstance());

  @override
  Future<PinCheck> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final remaining = _remaining(prefs);
    if (remaining > Duration.zero) {
      return PinCheck(PinStatus.locked, remaining);
    }
    final salt = prefs.getString(_pinSaltKey);
    final stored = prefs.getString(_pinHashKey);
    if (salt == null || stored == null) return const PinCheck(PinStatus.wrong);

    final iterations = prefs.getInt(_pinIterationsKey);
    final isLegacy = iterations == null;
    final candidate = isLegacy
        ? _legacyHash(salt, pin)
        : await _derive(salt, pin, iterations);
    if (constantTimeEquals(utf8.encode(candidate), utf8.encode(stored))) {
      await _clearFailures(prefs);
      if (isLegacy) await setPin(pin); // migra para o hash lento
      return const PinCheck(PinStatus.ok);
    }

    final failures = (prefs.getInt(_failuresKey) ?? 0) + 1;
    final lock = pinLockFor(failures);
    await prefs.setInt(_failuresKey, failures);
    if (lock > Duration.zero) {
      await prefs.setInt(
        _lockedUntilKey,
        _now().add(lock).millisecondsSinceEpoch,
      );
    }
    return PinCheck(PinStatus.wrong, lock);
  }

  @override
  Future<List<TrashEntry>> lock(List<String> paths) async {
    final moved = await (await _repo()).moveToTrash(paths);
    if (moved.isNotEmpty) {
      await _forgetInMediaStore();
      // As miniaturas da galeria guardam a foto fora do Cofre.
      try {
        await purgeThumbnails([for (final e in moved) e.originalPath]);
      } catch (_) {}
    }
    return moved;
  }

  @override
  Future<List<TrashEntry>> list() async => (await _repo()).list();

  @override
  Future<void> unlock(List<TrashEntry> entries) async =>
      (await _repo()).restore(entries);
}
