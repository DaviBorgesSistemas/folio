import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/shared/media/media_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final thumbDir = Directory('${Directory.systemTemp.path}/folio_thumbs');
  late Directory root;

  Future<String> png(String name) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(
      const ui.Rect.fromLTWH(0, 0, 8, 8),
      ui.Paint()..color = const ui.Color(0xFFFF0000),
    );
    final image = await recorder.endRecording().toImage(8, 8);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${root.path}/$name')
      ..writeAsBytesSync(data!.buffer.asUint8List());
    return file.path;
  }

  int thumbCount() => thumbDir.existsSync() ? thumbDir.listSync().length : 0;

  Future<void> load(ImageProvider provider) async {
    final stream = provider.resolve(ImageConfiguration.empty);
    final done = Completer<void>();
    final listener = ImageStreamListener(
      (_, _) => done.complete(),
      onError: (e, _) => done.complete(),
    );
    stream.addListener(listener);
    await done.future;
    stream.removeListener(listener);
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('folio_thumb_test_');
    if (thumbDir.existsSync()) thumbDir.deleteSync(recursive: true);
  });

  tearDown(() async {
    await root.delete(recursive: true);
    if (thumbDir.existsSync()) thumbDir.deleteSync(recursive: true);
  });

  test('persist: false não grava miniatura em disco', () async {
    final path = await png('secreta.png');
    await load(mediaImage(path, cacheWidth: 200, persist: false));
    expect(thumbCount(), 0);
  });

  test('purgeThumbnails apaga só as miniaturas das fotos indicadas', () async {
    final a = await png('a.png');
    final b = await png('b.png');
    await load(mediaImage(a, cacheWidth: 200));
    await load(mediaImage(a, cacheWidth: 360));
    await load(mediaImage(b, cacheWidth: 200));
    expect(thumbCount(), 3);

    await purgeThumbnails([a]);

    expect(thumbCount(), 1);
  });
}
