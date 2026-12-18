import 'dart:async';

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
      buildItem(
        id: 'item-3',
        name: 'Кроссовки',
        category: ItemCategory.shoes,
      ),
    ],
  );
}

Widget wrap(
  RecommendationService service, {
  WardrobeRepository? wardrobe,
  OutfitContext initialContext = const OutfitContext(),
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: LooksScreen(
      recommendationService: service,
      wardrobe: wardrobe ?? buildWardrobe(),
      initialContext: initialContext,
    ),
  );
}

/// Service that records every requested context and returns fixed results.
class RecordingRecommendationService extends RecommendationService {
  RecordingRecommendationService({
    required super.wardrobe,
    required super.outfits,
    this.results = const <Recommendation>[],
  });

  final List<Recommendation> results;
  final List<OutfitContext> calls = <OutfitContext>[];

  @override
  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    calls.add(context);
    return results;
  }
}

/// Service whose recommendation future stays pending until completed.
class PendingRecommendationService extends RecommendationService {
  PendingRecommendationService({
    required super.wardrobe,
    required super.outfits,
  });

  final Completer<List<Recommendation>> completer =
      Completer<List<Recommendation>>();
  final List<OutfitContext> calls = <OutfitContext>[];

  @override
  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) {
    calls.add(context);
    return completer.future;
  }
}

/// Service that fails the first call, then returns [results].
class FlakyRecommendationService extends RecommendationService {
  FlakyRecommendationService({
    required super.wardrobe,
    required super.outfits,
    required this.results,
  });

  final List<Recommendation> results;
  int calls = 0;

  @override
  Future<List<Recommendation>> recommend(
    OutfitContext context, {
    DateTime? now,
    int limit = 5,
  }) async {
    calls += 1;
    if (calls == 1) {
      throw StateError('recommendations unavailable');
    }
    return results;
  }
}

Recommendation savedRecommendation() => Recommendation(
  itemIds: const <String>['item-1', 'item-2'],
  outfitId: 'outfit-1',
  styleScore: 85,
  reasons: const <String>['Все цвета сочетаются'],
  isNew: false,
);

Recommendation newRecommendation() => Recommendation(
  itemIds: const <String>['item-3', 'missing-item'],
  styleScore: 70,
  reasons: const <String>[],
  isNew: true,
);

void main() {
  testWidgets('shows a loading indicator while recommendations load',
      (tester) async {
    final service = PendingRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
    );

    await tester.pumpWidget(wrap(service));
    await tester.pump();

    expect(find.byKey(const Key('looks-loading')), findsOneWidget);

    service.completer.complete(const <Recommendation>[]);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-loading')), findsNothing);
  });

  testWidgets('shows the empty state when there are no recommendations',
      (tester) async {
    final service = RecordingRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
    );

    await tester.pumpWidget(wrap(service));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-empty')), findsOneWidget);
    expect(find.byKey(const Key('looks-list')), findsNothing);
    expect(find.text('Пока нет образов'), findsOneWidget);
  });

  testWidgets('renders labels, scores, item names and reasons',
      (tester) async {
    final service = RecordingRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
      results: <Recommendation>[savedRecommendation(), newRecommendation()],
    );

    await tester.pumpWidget(wrap(service));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-list')), findsOneWidget);
    expect(find.byKey(const Key('looks-item-0')), findsOneWidget);
    expect(find.byKey(const Key('looks-item-1')), findsOneWidget);

    expect(find.text('Сохранённый образ'), findsOneWidget);
    expect(find.text('Новый образ'), findsOneWidget);

    expect(find.byKey(const Key('looks-score-0')), findsOneWidget);
    expect(find.byKey(const Key('looks-score-1')), findsOneWidget);
    expect(find.text('Оценка стиля: 85'), findsOneWidget);
    expect(find.text('Оценка стиля: 70'), findsOneWidget);

    expect(find.text('Белая рубашка'), findsOneWidget);
    expect(find.text('Синие джинсы'), findsOneWidget);
    expect(find.text('Кроссовки'), findsOneWidget);
    expect(find.text('missing-item'), findsOneWidget);

    expect(find.text('Все цвета сочетаются'), findsOneWidget);
  });

  testWidgets('confirming a context reloads with the updated context',
      (tester) async {
    final service = RecordingRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
    );
    const initial = OutfitContext(
      season: Season.autumn,
      weather: Weather.rain,
      dayPart: DayPart.evening,
    );

    await tester.pumpWidget(wrap(service, initialContext: initial));
    await tester.pumpAndSettle();

    expect(service.calls, <OutfitContext>[initial]);

    await tester.ensureVisible(find.byKey(const Key('season-winter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('season-winter')));
    await tester.pumpAndSettle();

    expect(service.calls, hasLength(1));

    await tester.ensureVisible(find.byKey(const Key('context-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('context-confirm')));
    await tester.pumpAndSettle();

    expect(service.calls, hasLength(2));
    expect(
      service.calls.last,
      const OutfitContext(
        season: Season.winter,
        weather: Weather.rain,
        dayPart: DayPart.evening,
      ),
    );
  });

  testWidgets('refresh reloads for the current context', (tester) async {
    final service = RecordingRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
    );

    await tester.pumpWidget(wrap(service));
    await tester.pumpAndSettle();

    expect(service.calls, hasLength(1));

    await tester.tap(find.byKey(const Key('looks-refresh')));
    await tester.pumpAndSettle();

    expect(service.calls, hasLength(2));
    expect(service.calls.last, const OutfitContext());
  });

  testWidgets('shows an error with retry when loading fails',
      (tester) async {
    final service = FlakyRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
      results: <Recommendation>[savedRecommendation()],
    );

    await tester.pumpWidget(wrap(service));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-error')), findsOneWidget);

    await tester.tap(find.byKey(const Key('looks-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-error')), findsNothing);
    expect(find.byKey(const Key('looks-list')), findsOneWidget);
    expect(service.calls, 2);
  });

  testWidgets('keeps Apply visible and compacts the context panel on a phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = RecordingRecommendationService(
      wardrobe: buildWardrobe(),
      outfits: InMemoryOutfitRepository(),
    );

    await tester.pumpWidget(wrap(service));
    await tester.pumpAndSettle();

    final confirm = find.byKey(const Key('context-confirm'));
    expect(confirm, findsOneWidget);
    expect(confirm.hitTestable(), findsOneWidget);
    expect(tester.getRect(confirm).bottom, lessThanOrEqualTo(640));

    final selectorRect = tester.getRect(
      find.byKey(const Key('context-selector')),
    );
    expect(selectorRect.height, lessThan(640 * 0.35));
  });
}
