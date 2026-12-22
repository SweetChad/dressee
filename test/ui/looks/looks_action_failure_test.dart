import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/services/share/share_payload.dart';
import 'package:dressee/services/share/share_result.dart';
import 'package:dressee/services/share/share_service.dart';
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

InMemoryWardrobeRepository _wardrobe() => InMemoryWardrobeRepository(
  initialItems: <WardrobeItem>[
    _item('top', ItemCategory.top),
    _item('bottom', ItemCategory.bottom),
    _item('shoes', ItemCategory.shoes),
  ],
);

class _FailingLibrary implements LibraryRepository {
  @override
  Future<List<Outfit>> getFavorites() async => const <Outfit>[];

  @override
  Future<bool> isFavorite(String outfitId) async => false;

  @override
  Future<void> addFavorite(Outfit outfit) async {
    throw StateError('write failed');
  }

  @override
  Future<void> removeFavorite(String outfitId) async {}

  @override
  Future<List<HistoryEntry>> getHistory() async => const <HistoryEntry>[];

  @override
  Future<void> addToHistory(Outfit outfit, DateTime shownAt) async {
    throw StateError('write failed');
  }

  @override
  Future<void> clearHistory() async {}
}

class _ThrowingShare implements ShareService {
  @override
  Future<ShareResult> share(SharePayload payload) async {
    throw StateError('channel failed');
  }
}

Widget _wrap({
  required RecommendationService service,
  required WardrobeRepository wardrobe,
  LibraryRepository? library,
  ShareService? share,
}) => MaterialApp(
  theme: AppTheme.light(),
  home: LooksScreen(
    recommendationService: service,
    wardrobe: wardrobe,
    library: library,
    shareService: share,
  ),
);

Future<void> _tapAction(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('failed favorite shows an error instead of throwing', (
    tester,
  ) async {
    final wardrobe = _wardrobe();
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    await tester.pumpWidget(
      _wrap(
        service: service,
        wardrobe: wardrobe,
        library: _FailingLibrary(),
      ),
    );
    await tester.pumpAndSettle();

    await _tapAction(tester, 'looks-favorite-0');

    expect(find.text('Не удалось добавить в избранное'), findsOneWidget);
  });

  testWidgets('failed history save shows an error instead of throwing', (
    tester,
  ) async {
    final wardrobe = _wardrobe();
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    await tester.pumpWidget(
      _wrap(
        service: service,
        wardrobe: wardrobe,
        library: _FailingLibrary(),
      ),
    );
    await tester.pumpAndSettle();

    await _tapAction(tester, 'looks-history-0');

    expect(find.text('Не удалось добавить в историю'), findsOneWidget);
  });

  testWidgets('throwing share service shows an error instead of throwing', (
    tester,
  ) async {
    final wardrobe = _wardrobe();
    final service = RecommendationService(
      wardrobe: wardrobe,
      outfits: InMemoryOutfitRepository(),
    );
    await tester.pumpWidget(
      _wrap(
        service: service,
        wardrobe: wardrobe,
        share: _ThrowingShare(),
      ),
    );
    await tester.pumpAndSettle();

    await _tapAction(tester, 'looks-share-0');

    expect(find.text('Не удалось поделиться'), findsOneWidget);
  });
}
