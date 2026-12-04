import 'dart:convert';
import 'dart:io';

import 'package:folio/features/trash/domain/repositories/trash_repository.dart';

const _indexName = '.index.json';

/// Lixeira própria: move (renomeia) os arquivos para uma pasta oculta no
/// mesmo volume e guarda de onde vieram em um índice JSON. O Cofre reusa a
/// mesma mecânica com outra pasta.
class TrashRepositoryImpl implements TrashRepository {
  TrashRepositoryImpl({this.folder = '/storage/emulated/0/.FolioTrash'});

  final String folder;

  Future<Directory> _dir() async {
    final dir = Directory(folder);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
      await File('$folder/.nomedia').create();
    }
    return dir;
  }

  File get _indexFile => File('$folder/$_indexName');

  Future<Map<String, dynamic>> _readIndex() async {
    try {
      final text = await _indexFile.readAsString();
      return Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeIndex(Map<String, dynamic> index) async {
    await _dir();
    await _indexFile.writeAsString(jsonEncode(index));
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
    var changed = false;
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
      } catch (_) {}
    }
    await _writeIndex(index);
  }

  /// Renomeia; se for outro volume (ex.: armazenamento privado do app),
  /// copia e só apaga a origem depois de conferir o tamanho.
  Future<bool> _move(String from, String to) async {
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
      } catch (_) {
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
  Future<void> deleteForever(List<TrashEntry> entries) async {
    final index = await _readIndex();
    for (final entry in entries) {
      try {
        await File(entry.trashPath).delete();
      } catch (_) {}
      index.remove(entry.trashPath);
    }
    await _writeIndex(index);
  }
}
