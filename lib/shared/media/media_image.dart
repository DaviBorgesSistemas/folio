import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:folio/features/read_device/data/datasources/device_scanner.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

/// Miniatura de foto (o próprio arquivo) ou de vídeo (quadro extraído).
ImageProvider mediaImage(String path, {int? cacheWidth}) {
  if (isVideoPath(path)) {
    return ResizeImage.resizeIfNeeded(cacheWidth, null, _VideoThumbnail(path));
  }
  if (cacheWidth == null) return FileImage(File(path));
  return _DiskThumbnail(path, _bucket(cacheWidth));
}

// Larguras fixas: evita uma miniatura em disco para cada tamanho de coluna.
int _bucket(int width) {
  for (final size in const [200, 360, 540, 800]) {
    if (width <= size) return size;
  }
  return width;
}

final _thumbDir = Directory('${Directory.systemTemp.path}/folio_thumbs');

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
    final cached = File('${_thumbDir.path}/${_hash(key)}.png');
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

    // Reaproveita o quadro já reduzido: grava o PNG e devolve ele mesmo.
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    if (data == null) throw StateError('Sem miniatura para $path');
    final bytes = data.buffer.asUint8List();
    try {
      await _thumbDir.create(recursive: true);
      await cached.writeAsBytes(bytes);
    } catch (_) {
      // Cache é só otimização; falhar aqui não pode quebrar a tela.
    }
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  /// FNV-1a de 64 bits: estável entre execuções (String.hashCode não é).
  static String _hash(_DiskThumbnail key) {
    var h = 0xcbf29ce484222325;
    for (final unit in '${key.path}|${key.stamp}|${key.width}'.codeUnits) {
      h = (h ^ unit) * 0x100000001b3;
    }
    return h.toUnsigned(64).toRadixString(16);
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
