import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/services/share/fallback_share_service.dart';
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

Future<void> tapShare(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('looks-share-0')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('looks-share-0')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('share falls back to clipboard when native sharing is unavailable',
      (tester) async {
    final wardrobe = InMemoryWardrobeRepository(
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
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    final copies = <String>[];
    final share = PlatformShareService(
      shareNative: (_) async => false,
      writeClipboard: (text) async => copies.add(text),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: wardrobe,
          shareService: share,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tapShare(tester);

    expect(copies, hasLength(1));
    expect(copies.single, contains('Новый образ'));
    expect(find.text('Текст скопирован'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('share shows a failure SnackBar when everything is unavailable',
      (tester) async {
    final wardrobe = InMemoryWardrobeRepository(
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
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    final share = PlatformShareService(
      shareNative: (_) async => throw StateError('no share'),
      writeClipboard: (_) async => throw StateError('no clipboard'),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LooksScreen(
          recommendationService: service,
          wardrobe: wardrobe,
          shareService: share,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tapShare(tester);

    expect(find.text('Не удалось поделиться'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
