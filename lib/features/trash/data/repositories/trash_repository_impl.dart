import 'dart:convert';
import 'package:folio/core/logging/app_log.dart';
import 'dart:io';

import 'package:folio/core/platform/media_sync.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';

const _indexName = '.index.json';
const _backupName = '.index.json.bak';
const _tempName = '.index.json.tmp';
const _corruptName = '.index.json.corrupt';

/// Lixeira própria: move (renomeia) os arquivos para uma pasta oculta no
/// mesmo volume e guarda de onde vieram em um índice JSON. O Cofre reusa a
/// mesma mecânica com outra pasta.
///
/// O índice nunca é zerado por erro de leitura: a escrita é atômica (arquivo
/// temporário + troca), há uma cópia `.bak` do último índice bom e, se os dois
/// estiverem ilegíveis, o arquivo estragado é guardado como `.corrupt`. Arquivos
/// que estão na pasta mas não no índice reaparecem em [list], para serem
/// restaurados em [orphanRestoreFolder].
class TrashRepositoryImpl implements TrashRepository {
  TrashRepositoryImpl({
    this.folder = '/storage/emulated/0/.FolioTrash',
    this.orphanRestoreFolder = '/storage/emulated/0/Pictures/Recuperados',
  });

  final String folder;

  /// Destino de restauração dos arquivos cujo local de origem se perdeu.
  final String orphanRestoreFolder;

  Future<Directory> _dir() async {
    final dir = Directory(folder);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
      await File('$folder/.nomedia').create();
    }
    return dir;
  }

  File get _indexFile => File('$folder/$_indexName');

  File _file(String name) => File('$folder/$name');

  /// Lê um índice; `null` se o arquivo não existe ou não é um índice válido.
  Future<Map<String, dynamic>?> _tryRead(File file) async {
    try {
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (e, s) {
      AppLog.error('trash_repository_impl', e, s);
      return null;
    }
  }

  Future<Map<String, dynamic>> _readIndex() async {
    final index = await _tryRead(_indexFile);
    if (index != null) return index;
    final backup = await _tryRead(_file(_backupName));
    if (backup != null) return backup;
    // Sem índice legível. Se havia um arquivo, guarda-o em vez de sobrescrevê-lo.
    try {
      if (await _indexFile.exists()) {
        await _indexFile.rename('$folder/$_corruptName');
      }
    } catch (e, s) {
      AppLog.error('trash_repository_impl', e, s);
    }
    return {};
  }

  /// Escrita atômica: grava num temporário, guarda o índice atual como `.bak`
  /// e só então põe o novo no lugar. Uma falha no meio nunca deixa o índice
  /// pela metade.
  Future<void> _writeIndex(Map<String, dynamic> index) async {
    await _dir();
    final temp = _file(_tempName);
    await temp.writeAsString(jsonEncode(index), flush: true);
    if (await _indexFile.exists()) {
      await _indexFile.rename('$folder/$_backupName');
    }
    await temp.rename(_indexFile.path);
  }

  /// Acrescenta ao índice os arquivos da pasta que ele não conhece. Devolve
  /// `true` se algo foi acrescentado.
  Future<bool> _adoptOrphans(Map<String, dynamic> index) async {
    final dir = Directory(folder);
    if (!await dir.exists()) return false;
    var changed = false;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final key = '$folder/$name';
      if (name.startsWith('.') || index.containsKey(key)) continue;
      final match = RegExp(r'^(\d+)_\d+_(.+)$').firstMatch(name);
      final original = match?.group(2) ?? name;
      final at =
          int.tryParse(match?.group(1) ?? '') ??
          (await entity.lastModified()).millisecondsSinceEpoch;
      index[key] = {'original': '$orphanRestoreFolder/$original', 'at': at};
      changed = true;
    }
    return changed;
  }

  @override
  Future<List<TrashEntry>> moveToTrash(List<String> paths) async {
    await _dir();
    final index = await _readIndex();
    final moved = <TrashEntry>[];
    final now = DateTime.now();
    for (var i = 0; i < paths.length; i++) {
      final original = paths[i];
      final name = original.split(RegExp(r'[\/]')).last;
      final target = '$folder/${now.millisecondsSinceEpoch}_${i}_$name';
      if (!await _move(original, target)) continue;
      index[target] = {'original': original, 'at': now.millisecondsSinceEpoch};
      moved.add(
        TrashEntry(trashPath: target, originalPath: original, deletedAt: now),
      );
    }
    await _writeIndex(index);
    return moved;
  }

  @override
  Future<List<TrashEntry>> list() async {
    final index = await _readIndex();
    final entries = <TrashEntry>[];
    var changed = await _adoptOrphans(index);
    for (final key in index.keys.toList()) {
      if (!await File(key).exists()) {
        index.remove(key);
        changed = true;
        continue;
      }
      final value = Map<String, dynamic>.from(index[key] as Map);
      entries.add(
        TrashEntry(
          trashPath: key,
          originalPath: value['original'] as String,
          deletedAt: DateTime.fromMillisecondsSinceEpoch(value['at'] as int),
        ),
      );
    }
    if (changed) await _writeIndex(index);
    entries.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return entries;
  }

  @override
  Future<void> restore(List<TrashEntry> entries) async {
    final index = await _readIndex();
    for (final entry in entries) {
      final target = await _freePath(entry.originalPath);
      try {
        await Directory(File(target).parent.path).create(recursive: true);
        if (await _move(entry.trashPath, target)) {
          index.remove(entry.trashPath);
        }
      } catch (e, s) {
        AppLog.error('trash_repository_impl', e, s);
      }
    }
    await _writeIndex(index);
  }

  /// Traz para esta pasta os itens de [other], mantendo o caminho de origem e a
  /// data. O arquivo vai direto de uma pasta para a outra, sem passar pelo
  /// local original (por isso nunca fica visível na galeria nem é renomeado).
  /// Devolve quantos itens foram movidos.
  Future<int> importFrom(TrashRepositoryImpl other) async {
    final entries = await other.list();
    if (entries.isEmpty) return 0;
    await _dir();
    final index = await _readIndex();
    final otherIndex = await other._readIndex();
    var moved = 0;
    for (final entry in entries) {
      final name = entry.trashPath.split(RegExp(r'[\/]')).last;
      var target = '$folder/$name';
      for (var n = 1; await File(target).exists(); n++) {
        target = '$folder/${DateTime.now().millisecondsSinceEpoch}_${n}_$name';
      }
      if (!await _move(entry.trashPath, target)) continue;
      index[target] = {
        'original': entry.originalPath,
        'at': entry.deletedAt.millisecondsSinceEpoch,
      };
      otherIndex.remove(entry.trashPath);
      // Grava a cada item: uma interrupção no meio não perde o que já passou.
      await _writeIndex(index);
      await other._writeIndex(otherIndex);
      moved++;
    }
    return moved;
  }

  /// Renomeia; se for outro volume (ex.: armazenamento privado do app),
  /// copia e só apaga a origem depois de conferir o tamanho.
  Future<bool> _move(String from, String to) async {
    final ok = await _moveFile(from, to);
    if (ok) await MediaSync.scan([from, to]);
    return ok;
  }

  Future<bool> _moveFile(String from, String to) async {
    try {
      await File(from).rename(to);
      return true;
    } on FileSystemException {
      try {
        final source = File(from);
        await source.copy(to);
        if (await File(to).length() != await source.length()) {
          await File(to).delete();
          return false;
        }
        await source.delete();
        return true;
      } catch (e, s) {
        AppLog.error('trash_repository_impl', e, s);
        return false;
      }
    }
  }

  /// Se já existe outro arquivo no caminho original, acrescenta "(1)", "(2)"…
  Future<String> _freePath(String path) async {
    if (!await File(path).exists()) return path;
    final dot = path.lastIndexOf('.');
    final base = dot > 0 ? path.substring(0, dot) : path;
    final ext = dot > 0 ? path.substring(dot) : '';
    for (var n = 1; ; n++) {
      final candidate = '$base ($n)$ext';
      if (!await File(candidate).exists()) return candidate;
    }
  }

  @override
  Future<int> purgeOlderThan(Duration age) async {
    final limit = DateTime.now().subtract(age);
    final old = [
      for (final entry in await list())
        if (entry.deletedAt.isBefore(limit)) entry,
    ];
    if (old.isNotEmpty) await deleteForever(old);
    return old.length;
  }

  @override
  Future<void> deleteForever(List<TrashEntry> entries) async {
    final index = await _readIndex();
    for (final entry in entries) {
      try {
        await File(entry.trashPath).delete();
      } catch (e, s) {
        AppLog.error('trash_repository_impl', e, s);
      }
      index.remove(entry.trashPath);
    }
    await _writeIndex(index);
  }
}
