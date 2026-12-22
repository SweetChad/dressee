import 'dart:convert';

import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows a notice when stored data is from a newer app version', (
    tester,
  ) async {
    final storage = InMemoryLocalStorage();
    const key = LocalWardrobeRepository.storageKey;
    final future = jsonEncode(<String, dynamic>{
      'schemaVersion': LocalDataMigrations.currentVersion + 10,
      'items': <dynamic>[],
    });
    await storage.write(key, future);
    final notices = SchemaVersionNotifier();
    final wardrobe = LocalWardrobeRepository(
      storage: storage,
      schemaNotices: notices,
    );

    await tester.pumpWidget(
      DresseeApp(
        wardrobe: wardrobe,
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        schemaNotices: notices,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text(
        'Данные созданы более новой версией приложения. Обновите приложение.',
      ),
      findsOneWidget,
    );
    expect(await storage.read(key), future);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
