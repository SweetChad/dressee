import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/context/context_selector.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpSelector(
    WidgetTester tester, {
    required OutfitContext initial,
    ValueChanged<OutfitContext>? onChanged,
    ValueChanged<OutfitContext>? onConfirmed,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ContextSelector(
            initial: initial,
            onChanged: onChanged ?? (_) {},
            onConfirmed: onConfirmed,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool isSelected(WidgetTester tester, String key) {
    return tester.widget<ChoiceChip>(find.byKey(Key(key))).selected;
  }

  const workContext = OutfitContext(
    season: Season.autumn,
    weather: Weather.cloudy,
    dayPart: DayPart.day,
    occasion: Occasion.work,
  );

  testWidgets('selects the chip matching the initial occasion',
      (tester) async {
    await pumpSelector(tester, initial: workContext);

    expect(isSelected(tester, 'occasion-work'), isTrue);
    expect(isSelected(tester, 'occasion-everyday'), isFalse);
  });

  testWidgets('offers chips for every occasion with stable keys',
      (tester) async {
    await pumpSelector(tester, initial: const OutfitContext());

    for (final occasion in Occasion.values) {
      expect(
        find.byKey(Key('occasion-${occasion.name}')),
        findsOneWidget,
        reason: 'missing chip for ${occasion.name}',
      );
    }
    expect(find.text('Повод'), findsOneWidget);
  });

  testWidgets('tapping an occasion chip reports the updated context',
      (tester) async {
    OutfitContext? reported;
    await pumpSelector(
      tester,
      initial: workContext,
      onChanged: (context) => reported = context,
    );

    await tester.ensureVisible(find.byKey(const Key('occasion-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('occasion-date')));
    await tester.pumpAndSettle();

    expect(isSelected(tester, 'occasion-date'), isTrue);
    expect(isSelected(tester, 'occasion-work'), isFalse);
    expect(
      reported,
      const OutfitContext(
        season: Season.autumn,
        weather: Weather.cloudy,
        dayPart: DayPart.day,
        occasion: Occasion.date,
      ),
    );
  });

  testWidgets('onConfirmed includes the pending occasion', (tester) async {
    OutfitContext? confirmed;
    await pumpSelector(
      tester,
      initial: workContext,
      onConfirmed: (context) => confirmed = context,
    );

    await tester.ensureVisible(find.byKey(const Key('occasion-sport')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('occasion-sport')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('context-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('context-confirm')));
    await tester.pumpAndSettle();

    expect(confirmed?.occasion, Occasion.sport);
  });
}
