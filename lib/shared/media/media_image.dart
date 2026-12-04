import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:folio/features/read_device/data/datasources/device_scanner.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

/// Miniatura de foto (o próprio arquivo) ou de vídeo (quadro extraído).
ImageProvider mediaImage(String path, {int? cacheWidth}) {
  final base = isVideoPath(path)
      ? _VideoThumbnail(path)
      : FileImage(File(path)) as ImageProvider;
  return ResizeImage.resizeIfNeeded(cacheWidth, null, base);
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
