import 'dart:io';
import 'dart:typed_data';

import 'package:dressee/data/local/file_photo_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FilePhotoStorage', () {
    late Directory temp;
    late Directory photosDirectory;
    late FilePhotoStorage storage;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('dressee_photo_storage_');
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

    Future<File> writeSource(String name, List<int> bytes) async {
      final file = File(
        '${temp.path}${Platform.pathSeparator}cache'
        '${Platform.pathSeparator}$name',
      );
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      return file;
    }

    test('copies the picked photo into the durable directory', () async {
      final bytes = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 1, 2, 3, 4]);
      final source = await writeSource('pick.jpg', bytes);

      final stored = await storage.persist(source.path);

      expect(stored, isNot(source.path));
      expect(
        stored.startsWith(
          '${photosDirectory.path}${Platform.pathSeparator}',
        ),
        isTrue,
      );
      expect(stored.endsWith('.jpg'), isTrue);
      expect(await File(stored).readAsBytes(), bytes);
      expect(await source.exists(), isTrue);
    });

    test('persisted copy survives deletion of the picker source', () async {
      final bytes = Uint8List.fromList(<int>[9, 8, 7, 6]);
      final source = await writeSource('cache-pick.jpg', bytes);
      final stored = await storage.persist(source.path);

      await source.delete();

      expect(await source.exists(), isFalse);
      expect(await File(stored).exists(), isTrue);
      expect(await File(stored).readAsBytes(), bytes);
    });

    test('creates the photos directory on demand', () async {
      final source = await writeSource('pick.png', <int>[1, 2, 3]);
      expect(await photosDirectory.exists(), isFalse);

      await storage.persist(source.path);

      expect(await photosDirectory.exists(), isTrue);
    });

    test('persisting the same source twice keeps both copies', () async {
      final source = await writeSource('pick.jpg', <int>[1, 2, 3]);

      final first = await storage.persist(source.path);
      final second = await storage.persist(source.path);

      expect(first, isNot(second));
      expect(await File(first).exists(), isTrue);
      expect(await File(second).exists(), isTrue);
    });

    test('returns a missing source path unchanged', () async {
      final missing = '${temp.path}${Platform.pathSeparator}missing.jpg';

      expect(await storage.persist(missing), missing);
    });

    test('does not copy a photo already inside the photos directory',
        () async {
      await photosDirectory.create(recursive: true);
      final existing = File(
        '${photosDirectory.path}${Platform.pathSeparator}existing.png',
      );
      await existing.writeAsBytes(<int>[1, 2, 3]);

      expect(await storage.persist(existing.path), existing.path);
    });

    test('falls back to .jpg for a source without a safe extension',
        () async {
      final source = await writeSource('pick', <int>[1, 2, 3]);

      final stored = await storage.persist(source.path);

      expect(stored.endsWith('.jpg'), isTrue);
    });
  });
}
