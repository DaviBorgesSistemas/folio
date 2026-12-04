import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
}
