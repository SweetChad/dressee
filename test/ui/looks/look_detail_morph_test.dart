import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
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
    return <Recommendation>[
      Recommendation(
        itemIds: const <String>['item-1', 'item-2'],
        outfitId: 'outfit-1',
        styleScore: 85,
        reasons: const <String>['Все цвета сочетаются'],
        isNew: false,
      ),
      Recommendation(
        itemIds: const <String>['item-3'],
        styleScore: 70,
        reasons: const <String>[],
        isNew: true,
      ),
    ];
  }
}

Widget _wrap({
  PreferenceRepository? preferences,
  LibraryRepository? library,
  bool disableAnimations = false,
}) {
  final screen = LooksScreen(
    recommendationService: _FixedRecommendationService(
      wardrobe: _wardrobe(),
      outfits: InMemoryOutfitRepository(),
    ),
    wardrobe: _wardrobe(),
    preferences: preferences,
    library: library,
  );
  Widget widget = screen;
  if (disableAnimations) {
    widget = MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: widget,
    );
  }
  return MaterialApp(theme: AppTheme.light(), home: widget);
}

Future<void> _openDetail(
  WidgetTester tester, {
  int index = 0,
  bool disableAnimations = false,
}) async {
  await tester.pumpWidget(
    _wrap(disableAnimations: disableAnimations),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('looks-item-$index')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'tapping a card opens the full-screen look detail and the close button returns to the feed',
    (tester) async {
      await _openDetail(tester);

      final detail = find.byKey(const Key('look-detail'));
      expect(detail, findsOneWidget);
      expect(
        find.descendant(
          of: detail,
          matching: find.text('Сохранённый образ'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detail,
          matching: find.text('Оценка стиля: 85'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('look-detail-close')), findsOneWidget);

      const context = OutfitContext();
      for (final label in <String>[
        seasonLabel(context.season),
        weatherLabel(context.weather),
        dayPartLabel(context.dayPart),
        occasionLabel(context.occasion),
      ]) {
        expect(
          find.descendant(of: detail, matching: find.text(label)),
          findsOneWidget,
        );
      }

      await tester.tap(find.byKey(const Key('look-detail-close')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('look-detail')), findsNothing);
      expect(find.byKey(const Key('looks-item-0')), findsOneWidget);
      expect(find.byKey(const Key('looks-list')), findsOneWidget);
    },
  );

  testWidgets('the card returns to its exact position in the feed', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    final card = find.byKey(const Key('looks-item-0'));
    final rectBefore = tester.getRect(card);

    await tester.tap(card);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('look-detail-close')));
    await tester.pumpAndSettle();

    final rectAfter = tester.getRect(card);
    expect(rectAfter.top, closeTo(rectBefore.top, 0.5));
    expect(rectAfter.bottom, closeTo(rectBefore.bottom, 0.5));
  });

  testWidgets(
    'keyboard Enter opens the detail and Escape closes it, returning focus to the card',
    (tester) async {
      await tester.pumpWidget(_wrap());
      await tester.pumpAndSettle();

      final detector = tester.widget<FocusableActionDetector>(
        find.byKey(const Key('looks-card-0')),
      );
      detector.focusNode!.requestFocus();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('look-detail')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('look-detail')), findsNothing);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'looks-card-0');
    },
  );

  testWidgets('keyboard Space also opens the detail', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    final detector = tester.widget<FocusableActionDetector>(
      find.byKey(const Key('looks-card-0')),
    );
    detector.focusNode!.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsOneWidget);
  });

  testWidgets('a cancelled tap does not open the detail', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('looks-item-0'))),
    );
    await gesture.moveBy(const Offset(80, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsNothing);
  });

  testWidgets('a rapid double tap opens the detail only once', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    final card = find.byKey(const Key('looks-item-0'));
    await tester.tap(card);
    await tester.tap(card, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsNothing);
    expect(find.byKey(const Key('looks-list')), findsOneWidget);
  });

  testWidgets('pressing a card action button does not open the detail', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(preferences: InMemoryPreferenceRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('looks-like-0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsNothing);
  });

  testWidgets(
    'reduced motion swaps the detail in without the morph flight',
    (tester) async {
      await _openDetail(tester, disableAnimations: true);
      await tester.pump(const Duration(milliseconds: 30));

      final detail = find.byKey(const Key('look-detail'));
      expect(detail, findsOneWidget);
      final route = ModalRoute.of(tester.element(detail))!;
      expect(route.animation!.isCompleted, isTrue);
      expect(tester.takeException(), isNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('look-detail')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('closing during the opening flight reverses cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('looks-item-0')));
    await tester.pump(const Duration(milliseconds: 40));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsNothing);
    expect(find.byKey(const Key('looks-list')), findsOneWidget);
    expect(find.byKey(const Key('looks-item-0')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('verdict buttons inside the detail update immediately', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(preferences: InMemoryPreferenceRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('looks-item-0')));
    await tester.pumpAndSettle();

    final detail = find.byKey(const Key('look-detail'));
    final likeInDetail = find.descendant(
      of: detail,
      matching: find.byKey(const Key('looks-like-0')),
    );
    await tester.tap(likeInDetail);
    await tester.pumpAndSettle();

    expect(detail, findsOneWidget);
    expect(
      find.descendant(of: detail, matching: find.byIcon(Icons.thumb_up)),
      findsOneWidget,
    );
  });

  testWidgets('dragging down past the threshold closes the detail', (
    tester,
  ) async {
    await _openDetail(tester);
    final detail = find.byKey(const Key('look-detail'));
    expect(detail, findsOneWidget);

    await tester.drag(detail, const Offset(0, 180));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('look-detail')), findsNothing);
    expect(find.byKey(const Key('looks-list')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('releasing a short downward drag snaps the detail back', (
    tester,
  ) async {
    await _openDetail(tester);
    final detail = find.byKey(const Key('look-detail'));
    final close = find.byKey(const Key('look-detail-close'));
    final before = tester.getCenter(close);

    await tester.drag(detail, const Offset(0, 40));
    await tester.pumpAndSettle();

    expect(detail, findsOneWidget);
    final after = tester.getCenter(close);
    expect(after.dy, closeTo(before.dy, 0.5));
    expect(tester.takeException(), isNull);
  });
}
