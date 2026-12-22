import 'dart:io';

import 'package:dressee/data/local/file_local_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('open creates the directory and removes stale temporary files', () async {
    final root = await Directory.systemTemp.createTemp('dressee_open_storage_');
    addTearDown(() async {
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    });
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}data',
    );
    await directory.create();
    final stale = File('${directory.path}${Platform.pathSeparator}stale.tmp');
    await stale.writeAsString('partial');

    final storage = await FileLocalStorage.open(directory.path);

    expect(await stale.exists(), isFalse);
    await storage.write('key', 'value');
    expect(await storage.read('key'), 'value');
  });
}
