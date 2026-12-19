import 'package:dressee/app/app_shell.dart';
import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('DresseeApp opens the Evaluation tab with its screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      DresseeApp(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in const ['Гардероб', 'Образы', 'Оценка', 'Профиль']) {
      expect(find.text(label), findsWidgets, reason: 'missing tab $label');
    }
    await tester.tap(find.text('Оценка'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evaluation-screen')), findsOneWidget);
  });

  testWidgets('DresseeShell placeholder navigates to evaluation page', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DresseeShell()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Оценка'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evaluation-page')), findsOneWidget);
  });
}
