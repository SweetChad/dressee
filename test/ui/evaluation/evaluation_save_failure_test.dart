import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/evaluation/evaluation_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WardrobeItem _item(String name, ItemCategory category) => WardrobeItem(
  id: 'id-$name',
  name: name,
  category: category,
  colors: const ['#000000'],
  seasons: Season.values.toSet(),
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 12, 1),
);

class _FailingOutfitRepository implements OutfitRepository {
  int saveCalls = 0;

  @override
  Future<List<Outfit>> getAll() async => const <Outfit>[];

  @override
  Future<Outfit?> getById(String id) async => null;

  @override
  Future<void> save(Outfit outfit) async {
    saveCalls += 1;
    throw StateError('disk full');
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> markShown(String id, DateTime shownAt) async {}
}

void main() {
  testWidgets('failed save shows an error and keeps the save button usable', (
    tester,
  ) async {
    final outfits = _FailingOutfitRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: EvaluationScreen(
          wardrobe: InMemoryWardrobeRepository(
            initialItems: [
              _item('Рубашка', ItemCategory.top),
              _item('Брюки', ItemCategory.bottom),
              _item('Туфли', ItemCategory.shoes),
            ],
          ),
          outfits: outfits,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('eval-item-id-Рубашка')));
    await tester.tap(find.byKey(const Key('eval-item-id-Брюки')));
    await tester.tap(find.byKey(const Key('eval-item-id-Туфли')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('evaluate-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-look-button')));
    await tester.pumpAndSettle();

    expect(outfits.saveCalls, 1);
    expect(find.text('Не удалось сохранить образ'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.byKey(const Key('save-look-button')),
    );
    expect(button.onPressed, isNotNull);
  });
}
