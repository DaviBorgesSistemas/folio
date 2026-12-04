import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VaultRepositoryImpl implements VaultRepository {
  // Versão antiga: pasta oculta no armazenamento compartilhado.
  static const _legacyFolder = '/storage/emulated/0/.FolioVault';

  TrashRepositoryImpl? _cached;

  /// Os arquivos ficam no armazenamento privado do app: nenhum outro app (nem
  /// gerenciador de arquivos) enxerga. Desinstalar o app apaga o Cofre.
  Future<TrashRepositoryImpl> _repo() async {
    final cached = _cached;
    if (cached != null) return cached;
    final base = await getApplicationSupportDirectory();
    final repo = TrashRepositoryImpl(folder: '${base.path}/vault');
    _cached = repo;
    await _migrateLegacy(repo);
    return repo;
  }

  /// Traz para o armazenamento privado o que foi bloqueado na versão antiga.
  Future<void> _migrateLegacy(TrashRepositoryImpl repo) async {
    if (!await Directory(_legacyFolder).exists()) return;
    final legacy = TrashRepositoryImpl(folder: _legacyFolder);
    final entries = await legacy.list();
    if (entries.isEmpty) return;
    await legacy.restore(entries);
    await repo.moveToTrash([for (final e in entries) e.originalPath]);
    await _forgetInMediaStore();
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

  // Pasta oculta (começa com ponto): o scanner da galeria ignora.
  final _files = TrashRepositoryImpl(folder: '/storage/emulated/0/.FolioVault');

  String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  @override
  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinHashKey) != null;
  }

  @override
  Future<void> setPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final random = Random.secure();
    final salt = base64Url.encode([
      for (var i = 0; i < 16; i++) random.nextInt(256),
    ]);
    await prefs.setString(_pinSaltKey, salt);
    await prefs.setString(_pinHashKey, _hash(salt, pin));
  }

  @override
  Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString(_pinSaltKey);
    final stored = prefs.getString(_pinHashKey);
    if (salt == null || stored == null) return false;
    return _hash(salt, pin) == stored;
  }

  @override
  Future<List<TrashEntry>> lock(List<String> paths) async {
    final moved = await (await _repo()).moveToTrash(paths);
    if (moved.isNotEmpty) await _forgetInMediaStore();
    return moved;
  }

  @override
  Future<List<TrashEntry>> list() async => (await _repo()).list();

  @override
  Future<void> unlock(List<TrashEntry> entries) async =>
      (await _repo()).restore(entries);
}
