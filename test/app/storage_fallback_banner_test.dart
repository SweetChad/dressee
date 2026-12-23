import 'package:dressee/data/local/local.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'shows a persistent banner and logs the reason when storage falls back',
    (tester) async {
      final storage = FallbackInMemoryLocalStorage('disk unavailable');
      final log = LocalErrorLog();

      await tester.pumpWidget(DresseeApp(storage: storage, errorLog: log));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('storage-fallback-banner')), findsOneWidget);
      expect(find.text('Данные не сохраняются'), findsOneWidget);
      expect(find.textContaining('Изменения пропадут'), findsOneWidget);
      expect(tester.takeException(), isNull);

      expect(log.entries, hasLength(1));
      expect(log.entries.single.message, contains('данные не сохраняются'));
      expect(log.entries.single.details, contains('disk unavailable'));

      for (final tab in <String>['Образы', 'Оценка', 'Профиль', 'Гардероб']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('storage-fallback-banner')),
          findsOneWidget,
        );
        expect(find.text('Данные не сохраняются'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'does not show the banner for intentionally injected in-memory storage',
    (tester) async {
      final log = LocalErrorLog();

      await tester.pumpWidget(
        DresseeApp(storage: InMemoryLocalStorage(), errorLog: log),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('storage-fallback-banner')), findsNothing);
      expect(find.text('Данные не сохраняются'), findsNothing);
      expect(log.entries, isEmpty);
    },
  );

  testWidgets('does not show the banner when no storage is passed', (
    tester,
  ) async {
    await tester.pumpWidget(DresseeApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('storage-fallback-banner')), findsNothing);
    expect(find.text('Данные не сохраняются'), findsNothing);
  });
}
