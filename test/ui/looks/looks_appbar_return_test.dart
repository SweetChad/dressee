import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(String id, String name, ItemCategory category) {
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

InMemoryWardrobeRepository _wardrobe() {
  return InMemoryWardrobeRepository(
    initialItems: <WardrobeItem>[
      _item('item-1', 'Белая рубашка', ItemCategory.top),
      _item('item-2', 'Синие джинсы', ItemCategory.bottom),
      _item('item-3', 'Кроссовки', ItemCategory.shoes),
    ],
  );
}

class _FixedRecommendationService extends RecommendationService {
  _FixedRecommendationService({
    required super.wardrobe,
    required super.outfits,
  });

  @override
  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    return List<Recommendation>.generate(
      8,
      (i) => Recommendation(
        itemIds: const <String>['item-1', 'item-2', 'item-3'],
        styleScore: 90 - i,
        reasons: const <String>[],
        isNew: i.isEven,
      ),
    );
  }
}

void main() {
  testWidgets('short upward scroll brings the looks app bar back', (
    tester,
  ) async {
    final wardrobe = _wardrobe();
    final service = _FixedRecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(recommendationService: service, wardrobe: wardrobe),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('looks-list')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, 0);

    await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 48));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('looks-appbar'))).height,
      kToolbarHeight,
    );
  });

  testWidgets('small upward gestures in a row restore the looks app bar', (
    tester,
  ) async {
    final wardrobe = _wardrobe();
    final service = _FixedRecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(recommendationService: service, wardrobe: wardrobe),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('looks-list')),
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, 0);

    await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 16));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 16));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 16));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byKey(const Key('looks-appbar'))).height,
      kToolbarHeight,
    );
  });
}
