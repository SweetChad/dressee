import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem buildItem({
  String id = 'item-1',
  String name = 'Белая рубашка',
  ItemCategory category = ItemCategory.top,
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
      buildItem(id: 'item-1', name: 'Белая рубашка'),
      buildItem(
        id: 'item-2',
        name: 'Синие джинсы',
        category: ItemCategory.bottom,
      ),
      buildItem(id: 'item-3', name: 'Кроссовки', category: ItemCategory.shoes),
    ],
  );
}

/// Service that immediately returns a fixed, long enough list to scroll.
class _FixedRecommendationService extends RecommendationService {
  _FixedRecommendationService({required super.wardrobe, required super.outfits});

  @override
  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    return List<Recommendation>.generate(
      8,
      (i) => Recommendation(
        itemIds: const ['item-1', 'item-2', 'item-3'],
        styleScore: 90 - i,
        reasons: const <String>[],
        isNew: i.isEven,
      ),
    );
  }
}

Widget wrap(RecommendationService service) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: LooksScreen(
      recommendationService: service,
      wardrobe: buildWardrobe(),
    ),
  );
}

_FixedRecommendationService _stubService() {
  return _FixedRecommendationService(
    wardrobe: buildWardrobe(),
    outfits: InMemoryOutfitRepository(),
  );
}

void main() {
  testWidgets('panel takes 2/10 and the feed 8/10 of the body', (tester) async {
    await tester.pumpWidget(wrap(_stubService()));
    await tester.pumpAndSettle();

    final selector = tester.getRect(find.byKey(const Key('context-selector')));
    final list = tester.getRect(find.byKey(const Key('looks-list')));
    expect(list.height / selector.height, inInclusiveRange(3.6, 4.4));
  });

  testWidgets('menu hides after scrolling down and returns after scrolling up', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(_stubService()));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('looks-appbar'))).height,
      kToolbarHeight,
    );

    await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, 0);

    await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 160));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('looks-appbar'))).height,
      kToolbarHeight,
    );
  });

  testWidgets('scrolling the context panel does not hide the menu', (tester) async {
    await tester.pumpWidget(wrap(_stubService()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -120));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byKey(const Key('looks-appbar'))).height,
      kToolbarHeight,
    );
  });
}
