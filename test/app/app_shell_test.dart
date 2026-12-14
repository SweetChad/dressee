import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dressee/app/app_shell.dart';

void main() {
  Future<void> pumpShell(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DresseeShell()));
    await tester.pumpAndSettle();
  }

  testWidgets('initial tab shows wardrobe placeholder', (tester) async {
    await pumpShell(tester);

    expect(find.byKey(const Key('wardrobe-page')), findsOneWidget);
    expect(find.text('Гардероб'), findsWidgets);
  });

  testWidgets('tapping "Образы" shows looks placeholder', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Образы'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('looks-page')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-page')), findsNothing);
  });

  testWidgets('tapping "Профиль" shows profile placeholder', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-page')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-page')), findsNothing);
  });

  testWidgets('navigation bar exists with three destinations', (tester) async {
    await pumpShell(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Гардероб'), findsWidgets);
    expect(find.text('Образы'), findsOneWidget);
    expect(find.text('Профиль'), findsOneWidget);
  });

  testWidgets('switching tabs does not throw exceptions', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Образы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Гардероб').last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
