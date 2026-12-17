import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem buildItem({
  required String id,
  required ItemCategory category,
}) {
  return WardrobeItem(
    id: id,
    name: id,
    category: category,
    colors: const <String>['#000000'],
    seasons: Season.values.toSet(),
    formality: Formality.casual,
    pattern: Pattern.solid,
    createdAt: DateTime(2026, 12, 14),
  );
}

void main() {
  testWidgets('liking a recommendation stores feedback for its combination',
      (tester) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        buildItem(id: 'top', category: ItemCategory.top),
        buildItem(id: 'bottom', category: ItemCategory.bottom),
        buildItem(id: 'shoes', category: ItemCategory.shoes),
      ],
    );
    final preferences = InMemoryPreferenceRepository();
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
      preferences: preferences,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: wardrobe,
          preferences: preferences,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-like-0')), findsOneWidget);
    expect(find.byKey(const Key('looks-dislike-0')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('looks-like-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('looks-like-0')));
    await tester.pumpAndSettle();

    final saved = await preferences.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.verdict, OutfitVerdict.like);
    expect(
      saved.single.itemIds,
      unorderedEquals(<String>['top', 'bottom', 'shoes']),
    );
    expect(find.text('Учтём: образ нравится'), findsOneWidget);
  });

  testWidgets('disliking overwrites the earlier verdict', (tester) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        buildItem(id: 'top', category: ItemCategory.top),
        buildItem(id: 'bottom', category: ItemCategory.bottom),
        buildItem(id: 'shoes', category: ItemCategory.shoes),
      ],
    );
    final preferences = InMemoryPreferenceRepository(
      initialFeedback: [
        OutfitFeedback(
          itemIds: const <String>['top', 'bottom', 'shoes'],
          verdict: OutfitVerdict.like,
          updatedAt: DateTime.utc(2026, 12, 14, 12),
        ),
      ],
    );
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
      preferences: preferences,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: wardrobe,
          preferences: preferences,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('looks-dislike-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('looks-dislike-0')));
    await tester.pumpAndSettle();

    final saved = await preferences.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.verdict, OutfitVerdict.dislike);
    expect(find.text('Учтём: образ не нравится'), findsOneWidget);
  });

  testWidgets('hides feedback actions when no preference repository is wired',
      (tester) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        buildItem(id: 'top', category: ItemCategory.top),
        buildItem(id: 'bottom', category: ItemCategory.bottom),
        buildItem(id: 'shoes', category: ItemCategory.shoes),
      ],
    );
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: wardrobe,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-like-0')), findsNothing);
    expect(find.byKey(const Key('looks-dislike-0')), findsNothing);
  });
}
