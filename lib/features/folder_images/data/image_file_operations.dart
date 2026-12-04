import 'dart:convert';
import 'package:folio/core/logging/app_log.dart';
import 'dart:io';

import 'package:folio/core/platform/media_sync.dart';

String _dirOf(String path) => path.substring(0, path.lastIndexOf('/'));

String _nameOf(String path) => path.substring(path.lastIndexOf('/') + 1);

/// Reserva um caminho livre em [dir]: acrescenta " (1)", " (2)"… se o nome já
/// existe. A reserva cria o arquivo vazio de forma exclusiva, então dois
/// pedidos ao mesmo tempo nunca recebem o mesmo caminho.
Future<String> _reservePath(String dir, String name) async {
  final dot = name.lastIndexOf('.');
  final base = dot < 0 ? name : name.substring(0, dot);
  final ext = dot < 0 ? '' : name.substring(dot);
  for (var i = 0; ; i++) {
    final candidate = i == 0 ? '$dir/$name' : '$dir/$base ($i)$ext';
    try {
      await File(candidate).create(exclusive: true);
      return candidate;
    } on PathExistsException {
      continue;
    }
  }
}

/// Copia [from] para [to] e confere o tamanho. Se algo falhar, apaga a cópia
/// parcial e repassa o erro.
Future<void> _copyChecked(String from, String to) async {
  try {
    await File(from).copy(to);
    if (await File(to).length() != await File(from).length()) {
      throw FileSystemException('A cópia saiu com tamanho diferente', to);
    }
  } catch (e, s) {
    AppLog.error('image_file_operations', e, s);
    await _deleteQuietly(to);
    rethrow;
  }
}

Future<void> _deleteQuietly(String path) async {
  try {
    await File(path).delete();
  } catch (e, s) {
    AppLog.error('image_file_operations', e, s);
  }
}

/// Copia a imagem para a pasta [destDir] e devolve o novo caminho.
Future<String> copyImage(String path, String destDir) async {
  await Directory(destDir).create(recursive: true);
  final target = await _reservePath(destDir, _nameOf(path));
  await _copyChecked(path, target);
  await MediaSync.scan([target]);
  return target;
}

/// Move a imagem para [destDir] (copia e apaga se for outro volume). A origem
/// só é apagada depois de a cópia ser conferida; se algo falhar, a origem fica
/// intacta e o destino parcial é removido.
Future<String> moveImage(String path, String destDir) async {
  await Directory(destDir).create(recursive: true);
  final target = await _reservePath(destDir, _nameOf(path));
  try {
    try {
      await File(path).rename(target);
    } on FileSystemException {
      await _copyChecked(path, target);
      await File(path).delete();
    }
  } catch (e, s) {
    AppLog.error('image_file_operations', e, s);
    // `_copyChecked` já limpa a cópia; aqui cobre o resto (inclusive a reserva
    // vazia, se nada foi escrito). A origem só é tocada depois da conferência.
    if (File(path).existsSync()) await _deleteQuietly(target);
    rethrow;
  }
  await MediaSync.scan([path, target]);
  return target;
}

/// Nome de arquivo/pasta aceitável: não vazio, sem separadores de caminho nem
/// NUL, diferente de "." e "..", e com até 255 bytes (limite do sistema).
bool isValidFileName(String name) {
  final n = name.trim();
  if (n.isEmpty || n == '.' || n == '..') return false;
  if (n.contains(RegExp(r'[\\/\x00]'))) return false;
  return utf8.encode(n).length <= 255;
}

/// Renomeia a imagem na própria pasta. Devolve null se o nome já existe.
/// Lança [ArgumentError] se [newName] não for um nome válido.
Future<String?> renameImage(String path, String newName) async {
  if (!isValidFileName(newName)) {
    throw ArgumentError.value(newName, 'newName', 'Nome inválido');
  }
  final target = '${_dirOf(path)}/$newName';
  if (target == path) return path;
  if (File(target).existsSync()) return null;
  await File(path).rename(target);
  await MediaSync.scan([path, target]);
  return target;
}
