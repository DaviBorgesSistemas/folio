import 'dart:io';
import 'package:folio/core/utils/media_type.dart';
import 'package:folio/core/logging/app_log.dart';
import 'dart:math';

const _statBatchSize = 64;
final _unknownDate = DateTime.fromMillisecondsSinceEpoch(0);

class FolderImage {
  const FolderImage({
    required this.path,
    required this.modified,
    required this.created,
    required this.size,
  });

  final String path;
  final DateTime modified;
  final DateTime created;
  final int size;

  String get name => path.split(RegExp(r'[\\/]')).last;
}

/// Lista as imagens de uma pasta com data e tamanho (sem ordem definida).
Future<List<FolderImage>> loadFolderImages(String folderPath) async {
  final files = <File>[];
  await for (final entity in Directory(
    folderPath,
  ).list(followLinks: false).handleError((_) {})) {
    if (entity is File && isMediaPath(entity.path)) files.add(entity);
  }

  final images = <FolderImage>[];
  for (var start = 0; start < files.length; start += _statBatchSize) {
    final end = min(start + _statBatchSize, files.length);
    images.addAll(
      await Future.wait(files.sublist(start, end).map(readFolderImage)),
    );
  }
  return images;
}

/// Lê data e tamanho de um único arquivo.
Future<FolderImage> readFolderImage(File file) async {
  try {
    final stat = await file.stat();
    // No Android não há data de criação: "changed" é a mais próxima.
    return FolderImage(
      path: file.path,
      modified: stat.modified,
      created: stat.changed,
      size: stat.size,
    );
  } catch (e, s) {
    AppLog.error('folder_images_loader', e, s);
    return FolderImage(
      path: file.path,
      modified: _unknownDate,
      created: _unknownDate,
      size: 0,
    );
  }
}
