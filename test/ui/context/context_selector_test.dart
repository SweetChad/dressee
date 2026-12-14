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

  const custom = OutfitContext(
    season: Season.autumn,
    weather: Weather.rain,
    dayPart: DayPart.evening,
  );

  group('initial state', () {
    testWidgets('selects the chips matching the initial context',
        (tester) async {
      await pumpSelector(tester, initial: custom);

      expect(isSelected(tester, 'season-autumn'), isTrue);
      expect(isSelected(tester, 'season-winter'), isFalse);
      expect(isSelected(tester, 'weather-rain'), isTrue);
      expect(isSelected(tester, 'weather-sunny'), isFalse);
      expect(isSelected(tester, 'daypart-evening'), isTrue);
      expect(isSelected(tester, 'daypart-day'), isFalse);
    });

    testWidgets('uses default context values', (tester) async {
      await pumpSelector(tester, initial: const OutfitContext());

      expect(isSelected(tester, 'season-summer'), isTrue);
      expect(isSelected(tester, 'weather-sunny'), isTrue);
      expect(isSelected(tester, 'daypart-day'), isTrue);
    });
  });

  group('selection changes', () {
    testWidgets('tapping a season chip updates state and reports context',
        (tester) async {
      OutfitContext? reported;
      await pumpSelector(
        tester,
        initial: custom,
        onChanged: (context) => reported = context,
      );

      await tester.tap(find.byKey(const Key('season-winter')));
      await tester.pumpAndSettle();

      expect(isSelected(tester, 'season-winter'), isTrue);
      expect(isSelected(tester, 'season-autumn'), isFalse);
      expect(
        reported,
        const OutfitContext(
          season: Season.winter,
          weather: Weather.rain,
          dayPart: DayPart.evening,
        ),
      );
    });

    testWidgets('tapping a weather chip updates state and reports context',
        (tester) async {
      OutfitContext? reported;
      await pumpSelector(
        tester,
        initial: custom,
        onChanged: (context) => reported = context,
      );

      await tester.tap(find.byKey(const Key('weather-snow')));
      await tester.pumpAndSettle();

      expect(isSelected(tester, 'weather-snow'), isTrue);
      expect(isSelected(tester, 'weather-rain'), isFalse);
      expect(
        reported,
        const OutfitContext(
          season: Season.autumn,
          weather: Weather.snow,
          dayPart: DayPart.evening,
        ),
      );
    });

    testWidgets('tapping a day part chip updates state and reports context',
        (tester) async {
      OutfitContext? reported;
      await pumpSelector(
        tester,
        initial: custom,
        onChanged: (context) => reported = context,
      );

      await tester.tap(find.byKey(const Key('daypart-morning')));
      await tester.pumpAndSettle();

      expect(isSelected(tester, 'daypart-morning'), isTrue);
      expect(isSelected(tester, 'daypart-evening'), isFalse);
      expect(
        reported,
        const OutfitContext(
          season: Season.autumn,
          weather: Weather.rain,
          dayPart: DayPart.morning,
        ),
      );
    });
  });

  group('confirm', () {
    testWidgets('calls onConfirmed with the current context', (tester) async {
      OutfitContext? confirmed;
      await pumpSelector(
        tester,
        initial: custom,
        onConfirmed: (context) => confirmed = context,
      );

      await tester.tap(find.byKey(const Key('context-confirm')));
      await tester.pumpAndSettle();

      expect(confirmed, custom);
    });

    testWidgets('onConfirmed reflects a pending selection', (tester) async {
      OutfitContext? confirmed;
      await pumpSelector(
        tester,
        initial: custom,
        onConfirmed: (context) => confirmed = context,
      );

      await tester.tap(find.byKey(const Key('weather-hot')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('context-confirm')));
      await tester.pumpAndSettle();

      expect(
        confirmed,
        const OutfitContext(
          season: Season.autumn,
          weather: Weather.hot,
          dayPart: DayPart.evening,
        ),
      );
    });
  });

  group('labels', () {
    testWidgets('renders all Russian section and option labels',
        (tester) async {
      await pumpSelector(tester, initial: custom);

      for (final label in const [
        'Сезон',
        'Зима',
        'Весна',
        'Лето',
        'Осень',
        'Погода',
        'Солнечно',
        'Облачно',
        'Дождь',
        'Снег',
        'Жарко',
        'Холодно',
        'Время',
        'Утро',
        'День',
        'Вечер',
        'Ночь',
      ]) {
        expect(find.text(label), findsOneWidget, reason: 'missing "$label"');
      }
    });
  });
}
