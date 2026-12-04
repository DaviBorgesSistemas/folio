import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory directory;
  late FavoritesRepositoryImpl repository;

  String createFile(String name) {
    final file = File('${directory.path}${Platform.pathSeparator}$name')
      ..writeAsStringSync('x');
    return file.path;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    directory = Directory.systemTemp.createTempSync('favorites_test');
    repository = FavoritesRepositoryImpl();
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test(
    'keeps favorites in the order they were added without duplicates',
    () async {
      final first = createFile('a.jpg');
      final second = createFile('b.jpg');

      await repository.add(first);
      await repository.add(second);
      await repository.add(first);

      expect(await repository.list(), [first, second]);
    },
  );

  test('toggle adds then removes and reports the new state', () async {
    final path = createFile('a.jpg');

    expect(await repository.toggle(path), isTrue);
    expect(await repository.isFavorite(path), isTrue);
    expect(await repository.toggle(path), isFalse);
    expect(await repository.isFavorite(path), isFalse);
  });

  test(
    'drops and persists the removal of files that no longer exist',
    () async {
      final kept = createFile('a.jpg');
      final deleted = createFile('b.jpg');
      await repository.add(kept);
      await repository.add(deleted);
      File(deleted).deleteSync();

      expect(await repository.list(), [kept]);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('favorite_paths'), [kept]);
    },
  );

  test('toggle e isFavorite não dependem de o arquivo existir', () async {
    final path = createFile('a.jpg');
    await repository.add(path);
    File(path).deleteSync();

    expect(await repository.isFavorite(path), isTrue);
    expect(await repository.toggle(path), isFalse);
  });
}
