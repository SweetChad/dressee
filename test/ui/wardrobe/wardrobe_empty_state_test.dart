import 'package:dressee/data/data.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('empty wardrobe offers a clear add call to action', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(repository: InMemoryWardrobeRepository()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Гардероб пока пуст'), findsOneWidget);
    expect(
      find.text(
        'Добавьте первую вещь по фото, и приложение начнёт подбирать образы.',
      ),
      findsOneWidget,
    );

    final button = find.byKey(const Key('wardrobe-empty-add'));
    expect(button, findsOneWidget);
    expect(
      find.descendant(of: button, matching: find.text('Добавить вещь')),
      findsOneWidget,
    );

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
  });
}
