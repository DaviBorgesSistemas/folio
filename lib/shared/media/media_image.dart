import 'dart:typed_data';
import 'dart:io';
import 'package:folio/core/utils/media_type.dart';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/painting.dart';
import 'package:image/image.dart' as img;
import 'package:video_thumbnail/video_thumbnail.dart';

/// Miniatura de foto (o próprio arquivo) ou de vídeo (quadro extraído).
///
/// Com [persist] falso (arquivos sensíveis, como o Cofre) nada é gravado em
/// disco: a foto é decodificada reduzida só em memória.
ImageProvider mediaImage(String path, {int? cacheWidth, bool persist = true}) {
  if (isVideoPath(path)) {
    return ResizeImage.resizeIfNeeded(cacheWidth, null, _VideoThumbnail(path));
  }
  if (cacheWidth == null) return FileImage(File(path));
  if (!persist) return ResizeImage(FileImage(File(path)), width: cacheWidth);
  return _DiskThumbnail(path, _bucket(cacheWidth));
}

/// Apaga do disco as miniaturas dessas fotos (ex.: ao movê-las para o Cofre)
/// e esvazia o cache de imagens decodificadas em memória.
Future<void> purgeThumbnails(Iterable<String> paths) async {
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
  if (!await _thumbDir.exists()) return;
  final prefixes = {for (final path in paths) '${_hash(path)}_'};
  await for (final entity in _thumbDir.list()) {
    final name = entity.uri.pathSegments.last;
    if (prefixes.any(name.startsWith)) {
      try {
        await entity.delete();
      } catch (_) {}
    }
  }
}

/// Limite do cache de miniaturas em disco.
const thumbnailCacheLimitBytes = 200 * 1024 * 1024;

/// Mantém o cache de miniaturas abaixo de [maxBytes]: apaga as mais antigas
/// (por data de gravação) até caber em 80% do limite.
/// Miniaturas de fotos alteradas ficam órfãs (o nome inclui data e tamanho) e
/// saem por aqui também. [dir] existe só para teste.
Future<void> trimThumbnailCache({
  int maxBytes = thumbnailCacheLimitBytes,
  Directory? dir,
}) async {
  final folder = dir ?? _thumbDir;
  try {
    if (!await folder.exists()) return;
    final files = <(File, FileStat)>[];
    var total = 0;
    await for (final entity in folder.list()) {
      if (entity is! File) continue;
      final stat = await entity.stat();
      files.add((entity, stat));
      total += stat.size;
    }
    if (total <= maxBytes) return;
    files.sort((x, y) => x.$2.modified.compareTo(y.$2.modified));
    final target = (maxBytes * 0.8).round();
    for (final (file, stat) in files) {
      if (total <= target) break;
      try {
        await file.delete();
        total -= stat.size;
      } catch (_) {}
    }
  } catch (_) {
    // Cache é só otimização.
  }
}

bool _mayHaveAlpha(String path) {
  final dot = path.lastIndexOf('.');
  final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
  return const {'png', 'webp', 'gif', 'heic', 'heif', 'bmp'}.contains(ext);
}

/// Roda em outro isolate: codifica RGBA em JPEG (qualidade 85).
Uint8List _encodeJpeg((Uint8List, int, int) args) {
  final (rgba, width, height) = args;
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    numChannels: 4,
  );
  return Uint8List.fromList(img.encodeJpg(image, quality: 85));
}

// Larguras fixas: evita uma miniatura em disco para cada tamanho de coluna.
int _bucket(int width) {
  for (final size in const [200, 360, 540, 800]) {
    if (width <= size) return size;
  }
  return width;
}

final _thumbDir = Directory('${Directory.systemTemp.path}/folio_thumbs');

/// FNV-1a de 64 bits: estável entre execuções (String.hashCode não é).
/// O nome da miniatura começa pelo hash do caminho, para poder apagá-las.
String _hash(String text) {
  var h = 0xcbf29ce484222325;
  for (final unit in text.codeUnits) {
    h = (h ^ unit) * 0x100000001b3;
  }
  return h.toUnsigned(64).toRadixString(16);
}

/// Miniatura de foto com cache em disco: na primeira vez decodifica o
/// original reduzido e grava um PNG pequeno; depois lê só o PNG.
class _DiskThumbnail extends ImageProvider<_DiskThumbnail> {
  const _DiskThumbnail(this.path, this.width, [this.stamp = '']);

  final String path;
  final int width;

  /// Data de modificação + tamanho: invalida a miniatura se o arquivo mudar.
  final String stamp;

  @override
  Future<_DiskThumbnail> obtainKey(ImageConfiguration configuration) async {
    try {
      final stat = await File(path).stat();
      return _DiskThumbnail(
        path,
        width,
        '${stat.modified.millisecondsSinceEpoch}-${stat.size}',
      );
    } catch (_) {
      return this;
    }
  }

  @override
  ImageStreamCompleter loadImage(
    _DiskThumbnail key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: 1);

  Future<ui.Codec> _load(
    _DiskThumbnail key,
    ImageDecoderCallback decode,
  ) async {
    // JPEG é ~10x menor que PNG para foto. Formatos que podem ter
    // transparência continuam em PNG.
    final asPng = _mayHaveAlpha(key.path);
    final cached = File(
      '${_thumbDir.path}/${_hash(key.path)}_${_hash('${key.stamp}|${key.width}')}'
      '.${asPng ? 'png' : 'jpg'}',
    );
    try {
      if (await cached.exists()) {
        final bytes = await cached.readAsBytes();
        return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
      }
    } catch (_) {
      // Miniatura corrompida: recria abaixo.
    }

    final original = await ui.ImmutableBuffer.fromFilePath(path);
    final codec = await decode(
      original,
      getTargetSize: (w, h) => w <= width
          ? ui.TargetImageSize(width: w, height: h)
          : ui.TargetImageSize(width: width, height: (h * width / w).round()),
    );
    if (codec.frameCount != 1) return codec; // GIF animado: sem cache.

    // Reaproveita o quadro já reduzido: grava a miniatura e devolve ela mesma.
    final frame = await codec.getNextFrame();
    final thumbW = frame.image.width;
    final thumbH = frame.image.height;
    final data = asPng
        ? await frame.image.toByteData(format: ui.ImageByteFormat.png)
        : await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    frame.image.dispose();
    codec.dispose();
    if (data == null) throw StateError('Sem miniatura para $path');
    final bytes = asPng
        ? data.buffer.asUint8List()
        : await compute(_encodeJpeg, (
            data.buffer.asUint8List(),
            thumbW,
            thumbH,
          ));
    try {
      await _thumbDir.create(recursive: true);
      await cached.writeAsBytes(bytes);
    } catch (_) {
      // Cache é só otimização; falhar aqui não pode quebrar a tela.
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is _DiskThumbnail &&
      other.path == path &&
      other.width == width &&
      other.stamp == stamp;

  @override
  int get hashCode => Object.hash(path, width, stamp);
}

class _VideoThumbnail extends ImageProvider<_VideoThumbnail> {
  const _VideoThumbnail(this.path);

  final String path;

  @override
  Future<_VideoThumbnail> obtainKey(ImageConfiguration configuration) =>
      Future.value(this);

  @override
  ImageStreamCompleter loadImage(
    _VideoThumbnail key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await VideoThumbnail.thumbnailData(
      video: path,
      imageFormat: ImageFormat.JPEG,
      maxWidth: 480,
      quality: 70,
    );
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Sem miniatura para $path');
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) =>
      other is _VideoThumbnail && other.path == path;

  @override
  int get hashCode => path.hashCode;
}
