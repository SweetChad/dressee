import 'dart:io';

import 'package:dressee/data/local/file_photo_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temp;
  late Directory photosDirectory;
  late FilePhotoStorage storage;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('dressee_photo_delete_');
    photosDirectory = Directory(
      '${temp.path}${Platform.pathSeparator}documents'
      '${Platform.pathSeparator}photos',
    );
    storage = FilePhotoStorage(photosDirectory);
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('deletes a photo inside its durable directory', () async {
    final source = File('${temp.path}${Platform.pathSeparator}pick.jpg');
    await source.writeAsBytes(<int>[1, 2, 3]);
    final stored = await storage.persist(source.path);
    expect(await File(stored).exists(), isTrue);

    await storage.delete(stored);

    expect(await File(stored).exists(), isFalse);
  });

  test('never deletes a file outside its durable directory', () async {
    final outside = File('${temp.path}${Platform.pathSeparator}outside.jpg');
    await outside.writeAsBytes(<int>[1, 2, 3]);

    await storage.delete(outside.path);

    expect(await outside.exists(), isTrue);
  });

  test('deleting a missing path is a safe no-op', () async {
    await storage.delete(
      '${photosDirectory.path}${Platform.pathSeparator}missing.jpg',
    );
  });
}
