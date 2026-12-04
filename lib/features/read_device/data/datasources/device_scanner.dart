import 'dart:io';
import 'dart:math';

import 'package:folio/features/read_device/domain/entities/scan_models.dart';

const _storageRoot = '/storage/emulated/0';
const _androidDataFolderName = 'Android';
const _imageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'gif',
  'webp',
  'bmp',
  'heic',
  'heif',
};
const _videoExtensions = {
  'mp4',
  'mkv',
  'mov',
  'avi',
  'webm',
  '3gp',
  'm4v',
  'mpeg',
  'mpg',
};
const _emptyFoldersPerProgressUpdate = 25;
const _maxCoversPerFolder = 4;
const _statBatchSize = 64;

typedef _DatedImage = ({String path, DateTime modified});
typedef _FolderImages = ({int count, List<String> covers, DateTime? modified});
final _unknownDate = DateTime.fromMillisecondsSinceEpoch(0);

/// Pastas de mídia do WhatsApp (Android 11+ guarda fora das pastas públicas).
const _whatsAppMediaRoots = [
  '$_storageRoot/Android/media/com.whatsapp/WhatsApp/Media',
  '$_storageRoot/Android/media/com.whatsapp.w4b/WhatsApp Business/Media',
];

/// Stickers, fotos de perfil e afins não são "mídia baixada".
final _whatsAppExcluded = RegExp(
  r'sticker|profile|avatar|wallpaper|backup|database|status',
  caseSensitive: false,
);

Stream<ScanState> scanStorage({bool includeWhatsApp = false}) async* {
  final folders = await _listFolders(
    Directory(_storageRoot),
    includeWhatsApp: includeWhatsApp,
  );
  final rows = <ScanRow>[];
  var imagesFound = 0;

  ScanState snapshot(int foldersChecked) => ScanState(
    found: imagesFound,
    progress: foldersChecked / folders.length,
    rows: List.of(rows),
  );

  yield snapshot(0);

  for (var index = 0; index < folders.length; index++) {
    final folder = folders[index];
    final images = await _readImages(folder);

    if (images.count == 0) {
      if (index % _emptyFoldersPerProgressUpdate == 0) yield snapshot(index);
      continue;
    }

    final name = _baseName(folder.path);

    rows.add(ScanRow(name: name, path: folder.path, count: 0, isDone: false));
    yield snapshot(index);

    imagesFound += images.count;
    rows[rows.length - 1] = ScanRow(
      name: name,
      path: folder.path,
      count: images.count,
      isDone: true,
      covers: images.covers,
      modified: images.modified,
    );
    yield snapshot(index + 1);
  }

  yield snapshot(folders.length);
}

Stream<FileSystemEntity> _listEntitiesIgnoringErrors(Directory folder) =>
    folder.list(followLinks: false).handleError((_) {});

Future<List<Directory>> _listFolders(
  Directory root, {
  required bool includeWhatsApp,
}) async {
  final folders = <Directory>[root];
  final pending = <Directory>[root];
  if (includeWhatsApp) {
    for (final path in _whatsAppMediaRoots) {
      final media = Directory(path);
      if (!await media.exists()) continue;
      await for (final entity in _listEntitiesIgnoringErrors(media)) {
        if (entity is! Directory) continue;
        final name = _baseName(entity.path);
        if (name.startsWith('.') || _whatsAppExcluded.hasMatch(name)) continue;
        folders.add(entity);
      }
    }
  }

  while (pending.isNotEmpty) {
    final parent = pending.removeLast();
    await for (final entity in _listEntitiesIgnoringErrors(parent)) {
      if (entity is! Directory) continue;
      if (_isIgnoredFolder(entity, parent, root)) continue;
      if (_isWhatsApp(entity, includeWhatsApp)) continue;
      folders.add(entity);
      pending.add(entity);
    }
  }
  return folders;
}

bool _isIgnoredFolder(Directory folder, Directory parent, Directory root) {
  final name = _baseName(folder.path);
  final isHidden = name.startsWith('.');
  final isAndroidData =
      parent.path == root.path && name == _androidDataFolderName;
  return isHidden || isAndroidData;
}

Future<_FolderImages> _readImages(Directory folder) async {
  final images = <File>[];
  await for (final entity in _listEntitiesIgnoringErrors(folder)) {
    if (entity is File && isMediaPath(entity.path)) images.add(entity);
  }

  var newest = <_DatedImage>[];
  for (var start = 0; start < images.length; start += _statBatchSize) {
    final end = min(start + _statBatchSize, images.length);
    final batch = await Future.wait(images.sublist(start, end).map(_dated));
    newest = _keepNewest([...newest, ...batch]);
  }

  return (
    count: images.length,
    covers: [for (final image in newest) image.path],
    modified: newest.isEmpty ? null : newest.first.modified,
  );
}

List<_DatedImage> _keepNewest(List<_DatedImage> images) {
  images.sort((a, b) => b.modified.compareTo(a.modified));
  return images.take(_maxCoversPerFolder).toList();
}

Future<_DatedImage> _dated(File image) async {
  try {
    return (path: image.path, modified: (await image.stat()).modified);
  } catch (_) {
    return (path: image.path, modified: _unknownDate);
  }
}

String _extensionOf(String path) {
  final dotIndex = path.lastIndexOf('.');
  if (dotIndex < 0) return '';
  return path.substring(dotIndex + 1).toLowerCase();
}

bool isImagePath(String path) => _imageExtensions.contains(_extensionOf(path));

bool isVideoPath(String path) => _videoExtensions.contains(_extensionOf(path));

/// Foto ou vídeo: tudo que o app lista.
bool isMediaPath(String path) => isImagePath(path) || isVideoPath(path);

/// Pastas públicas do WhatsApp ("WhatsApp", "WhatsApp Images"…): só entram
/// quando o usuário liga a opção, e mesmo assim sem stickers e afins.
bool _isWhatsApp(Directory folder, bool includeWhatsApp) {
  final name = _baseName(folder.path);
  if (!name.toLowerCase().startsWith('whatsapp')) return false;
  return !includeWhatsApp || _whatsAppExcluded.hasMatch(name);
}

String _baseName(String path) => path.split(RegExp(r'[\/]')).last;
