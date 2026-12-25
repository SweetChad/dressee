import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class RecordingPhotoStorage implements PhotoStorage {
  RecordingPhotoStorage(this.storedPath);

  final String storedPath;
  final List<String> persistedSources = <String>[];

  @override
  Future<String> persist(String sourcePath) async {
    persistedSources.add(sourcePath);
    return storedPath;
  }
}

class ThrowingPhotoStorage implements PhotoStorage {
  @override
  Future<String> persist(String sourcePath) async {
    throw StateError('disk is full');
  }
}

WardrobeItem buildItem({
  required String id,
  required String name,
  required ItemCategory category,
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: const <String>['#FFFFFF'],
    seasons: Season.values.toSet(),
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime.utc(2026, 12, 14),
  );
}

void main() {
  testWidgets('item photo is persisted through photo storage before saving',
      (tester) async {
    final repository = InMemoryWardrobeRepository();
    final storage = RecordingPhotoStorage('/durable/item-photo.png');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: repository,
          photoStorage: storage,
          photoPicker: () async => '/cache/pick.png',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('add-item-name')), 'Платье');
    await tester.tap(find.byKey(const Key('add-item-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Верх').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(storage.persistedSources, <String>['/cache/pick.png']);
    expect(saved.single.photoPath, '/durable/item-photo.png');
    expect(
      find.byKey(Key('wardrobe-photo-${saved.single.id}')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('outfit photo is persisted through photo storage before saving',
      (tester) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        buildItem(
          id: 'top',
          name: 'Белая рубашка',
          category: ItemCategory.top,
        ),
        buildItem(
          id: 'bottom',
          name: 'Синие джинсы',
          category: ItemCategory.bottom,
        ),
      ],
    );
    final outfits = InMemoryOutfitRepository();
    final storage = RecordingPhotoStorage('/durable/outfit-photo.png');
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: outfits,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: wardrobe,
          photoStorage: storage,
          photoPicker: () async => '/cache/look.png',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('looks-add-outfit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('add-outfit-name')),
      'Образ для офиса',
    );
    await tester.tap(find.byKey(const Key('add-outfit-photo')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-outfit-item-top')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-outfit-item-top')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-outfit-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-outfit-save')));
    await tester.pumpAndSettle();

    final saved = await outfits.getAll();
    expect(saved, hasLength(1));
    expect(storage.persistedSources, <String>['/cache/look.png']);
    expect(saved.single.photoPath, '/durable/outfit-photo.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo storage failure shows a friendly error without saving',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: repository,
          photoStorage: ThrowingPhotoStorage(),
          photoPicker: () async => '/cache/pick.jpg',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось сохранить фото'), findsOneWidget);
    expect(find.byKey(const Key('add-item-photo-preview')), findsNothing);
    expect(await repository.getAll(), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
