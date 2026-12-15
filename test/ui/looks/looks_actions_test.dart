import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/services/share/share_result.dart';
import 'package:dressee/services/share/share_service.dart';
import 'package:dressee/services/share/stub_share_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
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
    createdAt: DateTime(2026, 12, 14),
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

Outfit buildSavedOutfit() => Outfit(
  id: 'outfit-saved',
  name: 'Сохранённый образ',
  itemIds: const <String>['top', 'bottom', 'shoes'],
  context: const OutfitContext(),
  createdAt: DateTime(2026, 12, 14),
);

Widget wrap({
  required RecommendationService service,
  required WardrobeRepository wardrobe,
  LibraryRepository? library,
  ShareService? shareService,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: LooksScreen(
      recommendationService: service,
      wardrobe: wardrobe,
      library: library,
      shareService: shareService,
    ),
  );
}

RecommendationService buildService({
  required WardrobeRepository wardrobe,
  OutfitRepository? outfits,
}) {
  return RecommendationService(
    wardrobe: wardrobe,
    outfits: outfits ?? InMemoryOutfitRepository(),
  );
}

Future<void> tapAction(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('favorite saves the generated outfit and adds it to favorites',
      (tester) async {
    final wardrobe = buildWardrobe();
    final outfits = InMemoryOutfitRepository();
    final library = InMemoryLibraryRepository();
    final service = buildService(wardrobe: wardrobe, outfits: outfits);

    await tester.pumpWidget(
      wrap(service: service, wardrobe: wardrobe, library: library),
    );
    await tester.pumpAndSettle();

    await tapAction(tester, 'looks-favorite-0');

    final favorites = await library.getFavorites();
    expect(favorites, hasLength(1));
    final saved = favorites.single;
    expect(saved.id, startsWith('generated-'));
    expect(saved.name, 'Новый образ');
    expect(saved.favorite, isTrue);
    expect(saved.itemIds, unorderedEquals(<String>['top', 'bottom', 'shoes']));

    final stored = await outfits.getById(saved.id);
    expect(stored, isNotNull);
    expect(stored!.favorite, isTrue);

    expect(find.text('Добавлено в избранное'), findsOneWidget);
  });

  testWidgets('history adds an entry with a recent date', (tester) async {
    final wardrobe = buildWardrobe();
    final library = InMemoryLibraryRepository();
    final service = buildService(wardrobe: wardrobe);

    await tester.pumpWidget(
      wrap(service: service, wardrobe: wardrobe, library: library),
    );
    await tester.pumpAndSettle();

    await tapAction(tester, 'looks-history-0');

    final history = await library.getHistory();
    expect(history, hasLength(1));
    final entry = history.single;
    expect(entry.outfit.id, startsWith('generated-'));
    expect(
      DateTime.now().difference(entry.shownAt).inMinutes,
      lessThan(1),
    );

    expect(find.text('Добавлено в историю'), findsOneWidget);
  });

  testWidgets('share sends a payload with the outfit name and shows a SnackBar',
      (tester) async {
    final wardrobe = buildWardrobe();
    final share = StubShareService();
    final service = buildService(wardrobe: wardrobe);

    await tester.pumpWidget(
      wrap(service: service, wardrobe: wardrobe, shareService: share),
    );
    await tester.pumpAndSettle();

    await tapAction(tester, 'looks-share-0');

    expect(share.calls, hasLength(1));
    final payload = share.calls.single;
    expect(payload.title, contains('Новый образ'));
    expect(payload.text, contains('Новый образ'));

    expect(find.text('Образ отправлен'), findsOneWidget);
  });

  testWidgets('existing saved outfit keeps its id when favorited',
      (tester) async {
    final wardrobe = buildWardrobe();
    final saved = buildSavedOutfit();
    final outfits = InMemoryOutfitRepository(initialOutfits: <Outfit>[saved]);
    final library = InMemoryLibraryRepository();
    final service = buildService(wardrobe: wardrobe, outfits: outfits);

    await tester.pumpWidget(
      wrap(service: service, wardrobe: wardrobe, library: library),
    );
    await tester.pumpAndSettle();

    await tapAction(tester, 'looks-favorite-0');

    final favorites = await library.getFavorites();
    expect(favorites, hasLength(1));
    expect(favorites.single.id, 'outfit-saved');
    expect(favorites.single.favorite, isTrue);

    final stored = await outfits.getById('outfit-saved');
    expect(stored, isNotNull);
    expect(stored!.favorite, isTrue);
  });

  testWidgets('failed share shows a failure SnackBar and does not crash',
      (tester) async {
    final wardrobe = buildWardrobe();
    final share = StubShareService(status: ShareStatus.failed);
    final service = buildService(wardrobe: wardrobe);

    await tester.pumpWidget(
      wrap(service: service, wardrobe: wardrobe, shareService: share),
    );
    await tester.pumpAndSettle();

    await tapAction(tester, 'looks-share-0');

    expect(share.calls, hasLength(1));
    expect(find.text('Не удалось поделиться'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
