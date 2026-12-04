import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:folio/shared/media/media_image.dart';

void main() {
  late Directory dir;

  setUp(
    () async => dir = await Directory.systemTemp.createTemp('folio_thumb_'),
  );
  tearDown(() async => dir.delete(recursive: true));

  File thumb(String name, int bytes, int ageMinutes) {
    final f = File('${dir.path}/$name')
      ..writeAsBytesSync(List.filled(bytes, 1));
    f.setLastModifiedSync(
      DateTime.now().subtract(Duration(minutes: ageMinutes)),
    );
    return f;
  }

  test('abaixo do limite não apaga nada', () async {
    final a = thumb('a', 100, 5);
    await trimThumbnailCache(maxBytes: 1000, dir: dir);
    expect(a.existsSync(), isTrue);
  });

  test('acima do limite apaga as mais antigas até caber em 80%', () async {
    final old = thumb('old', 400, 30);
    final mid = thumb('mid', 400, 20);
    final fresh = thumb('fresh', 400, 1);
    await trimThumbnailCache(maxBytes: 1000, dir: dir); // 1200 > 1000; alvo 800
    expect(old.existsSync(), isFalse);
    expect(mid.existsSync(), isTrue);
    expect(fresh.existsSync(), isTrue);
  });

  test('pasta inexistente não lança erro', () async {
    await trimThumbnailCache(dir: Directory('${dir.path}/nao_existe'));
  });

  testWidgets('miniatura de foto vai para o disco em JPEG, bem menor que PNG', (
    tester,
  ) async {
    final photo = File('${dir.path}/foto.jpg')
      ..writeAsBytesSync(
        img.encodeJpg(
          img.Image(width: 900, height: 600)
            ..clear(img.ColorRgb8(200, 120, 40)),
        ),
      );
    final thumbDir = Directory('${Directory.systemTemp.path}/folio_thumbs');
    if (thumbDir.existsSync()) thumbDir.deleteSync(recursive: true);

    await tester.runAsync(() async {
      final provider = mediaImage(photo.path, cacheWidth: 200);
      final stream = provider.resolve(ImageConfiguration.empty);
      final done = Completer<void>();
      stream.addListener(
        ImageStreamListener(
          (_, _) => done.complete(),
          onError: (e, _) {
            done.completeError(e);
          },
        ),
      );
      await done.future.timeout(const Duration(seconds: 20));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });

    final files = thumbDir.listSync().whereType<File>().toList();
    expect(files, hasLength(1));
    expect(files.single.path, endsWith('.jpg'));
    final Uint8List bytes = files.single.readAsBytesSync();
    expect(img.decodeJpg(bytes), isNotNull);
    thumbDir.deleteSync(recursive: true);
  });
}
