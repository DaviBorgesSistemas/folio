import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('folio_loader_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('lista só mídias da própria pasta, com tamanho', () async {
    File('${dir.path}/a.jpg').writeAsBytesSync(List.filled(10, 1));
    File('${dir.path}/b.mp4').writeAsBytesSync(List.filled(20, 1));
    File('${dir.path}/notas.txt').writeAsStringSync('x');
    Directory('${dir.path}/sub').createSync();
    File('${dir.path}/sub/c.jpg').writeAsBytesSync([1]);

    final images = await loadFolderImages(dir.path);

    expect(
      {for (final i in images) i.name: i.size},
      {'a.jpg': 10, 'b.mp4': 20},
    );
  });

  test('pasta que não existe vira lista vazia', () async {
    expect(await loadFolderImages('${dir.path}/sumiu'), isEmpty);
  });

  test('carrega todos mesmo passando de um lote de leitura', () async {
    for (var i = 0; i < 150; i++) {
      File('${dir.path}/$i.jpg').writeAsBytesSync([1]);
    }

    expect(await loadFolderImages(dir.path), hasLength(150));
  });
}
