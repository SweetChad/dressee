import 'dart:convert';
import 'dart:io';

import 'package:dressee/data/local/file_local_storage.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('dressee_storage_protect_');
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  File storageFile(String key) => File(
    '${directory.path}${Platform.pathSeparator}'
    '${FileLocalStorage.sanitizeKey(key)}.json',
  );

  test('removes stale temporary files when the storage starts', () {
    final stale = File('${storageFile('key').path}.tmp')
      ..writeAsStringSync('partial');
    expect(stale.existsSync(), isTrue);

    FileLocalStorage(directory.path);

    expect(stale.existsSync(), isFalse);
  });

  test('keeps the previous valid JSON as .bak before replacing it', () async {
    final storage = FileLocalStorage(directory.path);
    const key = 'dressee.wardrobe.v1';
    final first = jsonEncode(['first']);
    final second = jsonEncode(['second']);

    await storage.write(key, first);
    expect(File('${storageFile(key).path}.bak').existsSync(), isFalse);

    await storage.write(key, second);

    expect(await storage.read(key), second);
    expect(
      File('${storageFile(key).path}.bak').readAsStringSync(),
      first,
    );
  });

  test('recovers a corrupt main file from .bak and keeps the damaged copy',
      () async {
    final storage = FileLocalStorage(directory.path);
    const key = 'dressee.wardrobe.v1';
    final goodOld = jsonEncode(['old']);
    final goodNew = jsonEncode(['new']);

    await storage.write(key, goodOld);
    await storage.write(key, goodNew);
    final main = storageFile(key);
    main.writeAsStringSync('{broken json');

    expect(await storage.read(key), goodOld);
    expect(
      (storage as RecoverableLocalStorage).takeRecoveredFromBackup(),
      isTrue,
    );
    expect((storage).takeRecoveredFromBackup(), isFalse);

    final corrupt = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.contains('.corrupt-'))
        .toList();
    expect(corrupt, hasLength(1));
    expect(corrupt.single.readAsStringSync(), '{broken json');
  });

  test('does not overwrite a good .bak with a corrupted main file', () async {
    final storage = FileLocalStorage(directory.path);
    const key = 'dressee.wardrobe.v1';
    final goodOld = jsonEncode(['old']);
    final goodNew = jsonEncode(['new']);
    final goodThird = jsonEncode(['third']);

    await storage.write(key, goodOld);
    await storage.write(key, goodNew);
    storageFile(key).writeAsStringSync('not json');
    await storage.write(key, goodThird);

    final bak = File('${storageFile(key).path}.bak');
    expect(bak.readAsStringSync(), goodOld);

    storageFile(key).writeAsStringSync('still broken');
    expect(await storage.read(key), goodOld);
  });

  test('deleting a JSON key removes its backup as well', () async {
    final storage = FileLocalStorage(directory.path);
    const key = 'dressee.wardrobe.v1';

    await storage.write(key, jsonEncode(['old']));
    await storage.write(key, jsonEncode(['new']));
    await storage.delete(key);

    expect(await storage.read(key), isNull);
    expect(File('${storageFile(key).path}.bak').existsSync(), isFalse);
  });
}
