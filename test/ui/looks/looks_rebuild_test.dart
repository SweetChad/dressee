import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/context/context_selector.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(String id, ItemCategory category) => WardrobeItem(
  id: id,
  name: id,
  category: category,
  colors: const <String>['#FFFFFF'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 14),
);

class _StubService extends RecommendationService {
  _StubService()
    : super(
        wardrobe: InMemoryWardrobeRepository(
          initialItems: <WardrobeItem>[
            _item('top', ItemCategory.top),
            _item('bottom', ItemCategory.bottom),
            _item('shoes', ItemCategory.shoes),
          ],
        ),
        outfits: InMemoryOutfitRepository(),
      );

  @override
  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    return List<Recommendation>.generate(
      8,
      (index) => Recommendation(
        itemIds: const <String>['top', 'bottom', 'shoes'],
        styleScore: 90 - index,
        reasons: const <String>[],
        isNew: index.isEven,
      ),
    );
  }
}

void main() {
  testWidgets('animating the menu does not rebuild the context selector', (
    tester,
  ) async {
    final service = _StubService();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: service.wardrobe,
        ),
      ),
    );
    await tester.pumpAndSettle();

    var selectorRebuilds = 0;
    final previous = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is ContextSelector) {
        selectorRebuilds += 1;
      }
    };
    addTearDown(() => debugOnRebuildDirtyWidget = previous);

    await tester.drag(
      find.byKey(const Key('looks-list')),
      const Offset(0, -120),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(selectorRebuilds, 0);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const Key('looks-appbar'))).height,
      0,
    );
  });
}
