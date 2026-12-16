import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    photoPath: '/photos/$id.jpg',
    createdAt: DateTime.utc(2026, 12, 14),
  );
}

InMemoryWardrobeRepository buildWardrobe() {
  return InMemoryWardrobeRepository(
    initialItems: <WardrobeItem>[
      buildItem(id: 'top', name: 'Белая рубашка', category: ItemCategory.top),
      buildItem(
        id: 'bottom',
        name: 'Синие джинсы',
        category: ItemCategory.bottom,
      ),
      buildItem(id: 'shoes', name: 'Кроссовки', category: ItemCategory.shoes),
    ],
  );
}

Widget wrapLooks({
  required RecommendationService service,
  required WardrobeRepository wardrobe,
  LibraryRepository? library,
  Future<String?> Function()? photoPicker,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: LooksScreen(
      recommendationService: service,
      wardrobe: wardrobe,
      library: library,
      photoPicker: photoPicker ?? () async => '/photos/look.jpg',
    ),
  );
}

void main() {
  testWidgets('creates a manual outfit with photo, name and selected items',
      (tester) async {
    final wardrobe = buildWardrobe();
    final outfits = InMemoryOutfitRepository();
    final library = InMemoryLibraryRepository();
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: outfits,
    );

    await tester.pumpWidget(
      wrapLooks(service: service, wardrobe: wardrobe, library: library),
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
    expect(find.byKey(const Key('add-outfit-photo-preview')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('add-outfit-item-top')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-outfit-item-top')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-outfit-item-bottom')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-outfit-item-bottom')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add-outfit-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-outfit-save')));
    await tester.pumpAndSettle();

    final saved = await outfits.getAll();
    expect(saved, hasLength(1));
    final outfit = saved.single;
    expect(outfit.name, 'Образ для офиса');
    expect(outfit.photoPath, '/photos/look.jpg');
    expect(outfit.itemIds, unorderedEquals(<String>['top', 'bottom']));
    expect(outfit.context, const OutfitContext());

    expect(find.text('Образ сохранён'), findsOneWidget);
    expect(find.text('Образ для офиса'), findsOneWidget);
  });

  testWidgets('outfit form blocks saving without name, photo and items',
      (tester) async {
    final wardrobe = buildWardrobe();
    final outfits = InMemoryOutfitRepository();
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: outfits,
    );

    await tester.pumpWidget(wrapLooks(service: service, wardrobe: wardrobe));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('looks-add-outfit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-outfit-save')));
    await tester.pumpAndSettle();

    expect(await outfits.getAll(), isEmpty);
    expect(find.text('Укажите название'), findsOneWidget);
    expect(find.text('Добавьте фото'), findsOneWidget);
    expect(find.text('Выберите хотя бы одну вещь'), findsOneWidget);
  });

  testWidgets('marks shown saved outfits so recency is recorded',
      (tester) async {
    final wardrobe = buildWardrobe();
    final saved = Outfit(
      id: 'outfit-1',
      name: 'Сохранённый образ',
      itemIds: const <String>['top', 'bottom', 'shoes'],
      context: const OutfitContext(),
      createdAt: DateTime(2026, 12, 14),
    );
    final outfits = InMemoryOutfitRepository(initialOutfits: <Outfit>[saved]);
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: outfits,
    );

    await tester.pumpWidget(wrapLooks(service: service, wardrobe: wardrobe));
    await tester.pumpAndSettle();

    final stored = await outfits.getById('outfit-1');
    expect(stored, isNotNull);
    expect(stored!.lastShownAt, isNotNull);
    expect(
      DateTime.now().difference(stored.lastShownAt!).inMinutes,
      lessThan(1),
    );
  });

  testWidgets('profile shows saved outfits with name, photo and date',
      (tester) async {
    final outfits = InMemoryOutfitRepository(
      initialOutfits: <Outfit>[
        Outfit(
          id: 'outfit-1',
          name: 'Образ для офиса',
          itemIds: const <String>['top', 'bottom'],
          context: const OutfitContext(),
          createdAt: DateTime(2026, 12, 14),
          photoPath: '/photos/look.jpg',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ProfileScreen(
          library: InMemoryLibraryRepository(),
          outfits: outfits,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Образы'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('outfit-item-outfit-1')), findsOneWidget);
    expect(find.byKey(const Key('outfit-photo-outfit-1')), findsOneWidget);
    expect(find.text('Образ для офиса'), findsOneWidget);
    expect(find.text('14.12.2026'), findsOneWidget);
  });
}
