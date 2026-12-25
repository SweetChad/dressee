import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/rules/style_engine.dart';
import 'package:dressee/ui/looks/look_card.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Recommendation recommendation) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: LookCard(
          index: 0,
          recommendation: recommendation,
          itemNames: const <String, String>{'top': 'Рубашка'},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows reason contributions as signed impact values', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        Recommendation(
          itemIds: const <String>['top'],
          styleScore: 75,
          reasons: const <String>[
            'Слишком много узоров (2).',
            'Подходит для повода «Работа».',
          ],
          contributions: const <StyleContribution>[
            StyleContribution(
              text: 'Слишком много узоров (2).',
              delta: -5,
            ),
            StyleContribution(
              text: 'Подходит для повода «Работа».',
              delta: 0,
            ),
          ],
          isNew: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Причины'), findsOneWidget);
    expect(find.text('Слишком много узоров (2).'), findsOneWidget);
    expect(find.text('-5'), findsOneWidget);
    expect(find.text('Подходит для повода «Работа».'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('falls back to plain reasons when no contributions are set', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        Recommendation(
          itemIds: const <String>['top'],
          styleScore: 100,
          reasons: const <String>['Все цвета сочетаются'],
          isNew: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Все цвета сочетаются'), findsOneWidget);
    expect(find.byKey(const Key('looks-score-0')), findsOneWidget);
  });
}
