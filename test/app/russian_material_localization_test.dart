import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app uses Russian Material localizations', (tester) async {
    await tester.pumpWidget(
      DresseeApp(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Гардероб').first);
    expect(Localizations.localeOf(context), const Locale('ru'));
    final material = MaterialLocalizations.of(context);
    expect(material.backButtonTooltip, 'Назад');
    expect(material.copyButtonLabel, 'Копировать');
    expect(material.pasteButtonLabel, 'Вставить');
  });
}
