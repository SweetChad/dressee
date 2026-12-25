import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/l10n/app_localizations.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ru'));

  test('ARB Russian strings cover the main screens', () {
    expect(l10n.tabWardrobe, 'Гардероб');
    expect(l10n.wardrobeEmptyTitle, 'Гардероб пока пуст');
    expect(l10n.looksEmptyTitle, 'Пока нет образов');
    expect(l10n.evaluationEmpty, 'В гардеробе пока нет вещей');
    expect(l10n.favoritesTabEmptyTitle, 'В избранном пока пусто');
    expect(l10n.colorCandidatePrompt, 'Цвета с фото — выберите основной');
    expect(l10n.ruleIncomplete('обувь'), 'Образ неполный: не хватает обувь.');
    expect(l10n.colorWhite, 'Белый');
    expect(l10n.colorWordWhite('feminine'), 'Белая');
  });

  test('Russian plural forms decline counts', () {
    expect(l10n.itemsAdded(1), 'Добавлена 1 вещь');
    expect(l10n.itemsAdded(2), 'Добавлено 2 вещи');
    expect(l10n.itemsAdded(3), 'Добавлено 3 вещи');
    expect(l10n.itemsAdded(5), 'Добавлено 5 вещей');
    expect(l10n.itemsAdded(11), 'Добавлено 11 вещей');
    expect(l10n.itemsAdded(21), 'Добавлена 21 вещь');
    expect(l10n.itemsAdded(0), 'Добавлено 0 вещей');

    expect(l10n.importedSummary(1, 0), 'Импортировано: 1 вещь, 0 образов');
    expect(l10n.importedSummary(2, 3), 'Импортировано: 2 вещи, 3 образа');
    expect(l10n.importedSummary(5, 11), 'Импортировано: 5 вещей, 11 образов');
    expect(
      l10n.backupSavedWithoutPhotos(1),
      'Резервная копия сохранена без 1 фото',
    );
    expect(
      l10n.backupSavedWithoutPhotos(3),
      'Резервная копия сохранена без 3 фото',
    );
  });

  testWidgets('DresseeApp provides ARB localizations for Russian', (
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

    final context = tester.element(find.text('Гардероб').first);
    expect(AppLocalizations.of(context), isNotNull);
    expect(AppLocalizations.of(context)!.tabWardrobe, 'Гардероб');
    expect(Localizations.localeOf(context), const Locale('ru'));
  });
}
