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
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ContextSelector(
            initial: initial,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('weather by season', () {
    testWidgets('summer hides the snow chip and keeps hot', (tester) async {
      await pumpSelector(tester, initial: const OutfitContext());

      expect(find.byKey(const Key('weather-snow')), findsNothing);
      expect(find.byKey(const Key('weather-hot')), findsOneWidget);
    });

    testWidgets('winter hides the hot chip and keeps snow', (tester) async {
      await pumpSelector(
        tester,
        initial: const OutfitContext(season: Season.winter, weather: Weather.snow),
      );

      expect(find.byKey(const Key('weather-hot')), findsNothing);
      expect(find.byKey(const Key('weather-snow')), findsOneWidget);
    });

    testWidgets('spring shows every weather chip', (tester) async {
      await pumpSelector(tester, initial: const OutfitContext(season: Season.spring));

      for (final weather in Weather.values) {
        expect(find.byKey(Key('weather-${weather.name}')), findsOneWidget);
      }
    });

    testWidgets('switching to winter resets hot weather to cloudy', (tester) async {
      OutfitContext? reported;
      await pumpSelector(
        tester,
        initial: const OutfitContext(season: Season.autumn, weather: Weather.hot),
        onChanged: (context) => reported = context,
      );

      await tester.tap(find.byKey(const Key('season-winter')));
      await tester.pumpAndSettle();

      expect(reported, isNotNull);
      expect(reported!.weather, Weather.cloudy);
    });
  });
}
