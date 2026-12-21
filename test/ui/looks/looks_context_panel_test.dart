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

Widget _wrap(RecommendationService service) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: LooksScreen(
      recommendationService: service,
      wardrobe: _wardrobe(),
    ),
  );
}

_FixedRecommendationService _service() {
  return _FixedRecommendationService(
    wardrobe: _wardrobe(),
    outfits: InMemoryOutfitRepository(),
  );
}

void main() {
  testWidgets(
    'expands the context panel so all sections are reachable and collapses it back',
    (tester) async {
      await tester.pumpWidget(_wrap(_service()));
      await tester.pumpAndSettle();

      final panel = find.byKey(const Key('looks-context-panel'));
      expect(panel, findsOneWidget);
      final collapsedHeight = tester.getSize(panel).height;

      final toggle = find.byKey(const Key('context-expand'));
      expect(toggle, findsOneWidget);

      await tester.tap(toggle);
      await tester.pumpAndSettle();

      final expandedHeight = tester.getSize(panel).height;
      expect(expandedHeight, greaterThan(collapsedHeight * 2));
      expect(find.byKey(const Key('context-confirm')).hitTestable(), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('occasion-work')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('occasion-work')).hitTestable(), findsOneWidget);

      await tester.tap(find.byKey(const Key('context-expand')));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, closeTo(collapsedHeight, 1));
    },
  );

  testWidgets(
    'hides both the app bar and the context panel while scrolling recommendations and restores them on scroll up',
    (tester) async {
      await tester.pumpWidget(_wrap(_service()));
      await tester.pumpAndSettle();

      final panel = find.byKey(const Key('looks-context-panel'));
      final initialPanelHeight = tester.getSize(panel).height;
      expect(initialPanelHeight, greaterThan(0));

      await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byKey(const Key('looks-appbar'))).height, 0);
      expect(tester.getSize(panel).height, 0);

      await tester.drag(find.byKey(const Key('looks-list')), const Offset(0, 160));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const Key('looks-appbar'))).height,
        kToolbarHeight,
      );
      expect(tester.getSize(panel).height, closeTo(initialPanelHeight, 1));
    },
  );
}
