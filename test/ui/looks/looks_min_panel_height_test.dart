import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item({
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

InMemoryWardrobeRepository _wardrobe() {
  return InMemoryWardrobeRepository(
    initialItems: <WardrobeItem>[
      _item(id: 'item-1', name: 'Белая рубашка', category: ItemCategory.top),
      _item(id: 'item-2', name: 'Синие джинсы', category: ItemCategory.bottom),
      _item(id: 'item-3', name: 'Кроссовки', category: ItemCategory.shoes),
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

/// Emulates a body shrunken by a persistent banner above the screen.
const _shortBodyHeight = 560.0;

void main() {
  testWidgets('keeps the context panel at its minimum height in a short body', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: SizedBox(
          width: 800,
          height: _shortBodyHeight,
          child: LooksScreen(
            recommendationService: _FixedRecommendationService(
              wardrobe: _wardrobe(),
              outfits: InMemoryOutfitRepository(),
            ),
            wardrobe: _wardrobe(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final panel = find.byKey(const Key('looks-context-panel'));
    expect(panel, findsOneWidget);
    // 20% of the short body (~100.8) is below the fixed header plus the
    // Apply button, so the panel clamps to the minimum height instead of
    // overflowing.
    expect(tester.getSize(panel).height, closeTo(112, 0.1));

    final confirm = find.byKey(const Key('context-confirm'));
    expect(confirm, findsOneWidget);
    expect(confirm.hitTestable(), findsOneWidget);

    final list = find.byKey(const Key('looks-list'));
    expect(list, findsOneWidget);
    expect(tester.getSize(list).height, greaterThan(0));
  });
}
