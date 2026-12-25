import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/photo_picker.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

StubRecognitionService _service(List<String> colors) {
  return StubRecognitionService(
    overrides: <String, RecognitionResult>{
      '/photos/item.jpg': RecognitionResult(
        items: <RecognizedItem>[
          RecognizedItem(
            category: ItemCategory.top,
            colors: colors,
            pattern: Pattern.solid,
            confidence: 0.9,
            suggestedName: 'Top',
          ),
        ],
        confidence: 0.9,
      ),
    },
  );
}

Future<void> _pumpWardrobe(
  WidgetTester tester, {
  required InMemoryWardrobeRepository repository,
  required StubRecognitionService recognition,
  required bool useLabColors,
  MultiPhotoPicker? multiPhotoPicker,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: WardrobeScreen(
        repository: repository,
        recognition: recognition,
        photoPicker: () async => '/photos/item.jpg',
        multiPhotoPicker: multiPhotoPicker,
        useLabColors: useLabColors,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Lab flag shows 2-3 named color options and saves the chosen one',
    (tester) async {
      final repository = InMemoryWardrobeRepository();
      final recognition = _service(const <String>[
        '#C81E28',
        '#1E8E3E',
        '#FFFFFF',
      ]);

      await _pumpWardrobe(
        tester,
        repository: repository,
        recognition: recognition,
        useLabColors: true,
      );

      await tester.tap(find.byKey(const Key('wardrobe-add-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-item-photo')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byKey(const Key('add-item-color')))
            .controller
            ?.text,
        '#C81E28',
      );
      expect(find.text('Цвета с фото — выберите основной'), findsOneWidget);
      expect(find.byKey(const Key('add-item-color-option-0')), findsOneWidget);
      expect(find.byKey(const Key('add-item-color-option-1')), findsOneWidget);
      expect(find.byKey(const Key('add-item-color-option-2')), findsOneWidget);
      expect(find.text('Красный · #C81E28'), findsOneWidget);
      expect(find.text('Зелёный · #1E8E3E'), findsOneWidget);
      expect(find.text('Белый · #FFFFFF'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('add-item-color-option-1')),
      );
      await tester.tap(find.byKey(const Key('add-item-color-option-1')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byKey(const Key('add-item-color')))
            .controller
            ?.text,
        '#1E8E3E',
      );

      await tester.enterText(
        find.byKey(const Key('add-item-name')),
        'Зелёная рубашка',
      );
      await tester.ensureVisible(find.byKey(const Key('add-item-category')));
      await tester.tap(find.byKey(const Key('add-item-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Верх').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('add-item-save')));
      await tester.tap(find.byKey(const Key('add-item-save')));
      await tester.pumpAndSettle();

      final saved = await repository.getAll();
      expect(saved, hasLength(1));
      expect(saved.single.colors, <String>['#1E8E3E']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Lab flag off keeps the old joined-color prefill', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = _service(const <String>[
      '#C81E28',
      '#1E8E3E',
      '#FFFFFF',
    ]);

    await _pumpWardrobe(
      tester,
      repository: repository,
      recognition: recognition,
      useLabColors: false,
    );

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add-item-color-option-0')), findsNothing);
    expect(find.text('Цвета с фото — выберите основной'), findsNothing);
    expect(
      tester.widget<TextField>(find.byKey(const Key('add-item-color')))
          .controller
          ?.text,
      '#C81E28, #1E8E3E, #FFFFFF',
    );
  });

  testWidgets('batch sheet offers color options when the Lab flag is on', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = _service(const <String>['#C81E28', '#FFFFFF']);

    await _pumpWardrobe(
      tester,
      repository: repository,
      recognition: recognition,
      useLabColors: true,
      multiPhotoPicker: () async => <String>['/photos/item.jpg'],
    );

    await tester.tap(find.byKey(const Key('wardrobe-batch-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-add-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-details-0')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('batch-color-option-0-0')), findsOneWidget);
    expect(find.byKey(const Key('batch-color-option-0-1')), findsOneWidget);
    expect(find.text('Красный · #C81E28'), findsOneWidget);
    expect(find.text('Белый · #FFFFFF'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('batch-color-option-0-1')),
    );
    await tester.tap(find.byKey(const Key('batch-color-option-0-1')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byKey(const Key('batch-color-0')))
          .controller
          ?.text,
      '#FFFFFF',
    );

    final categoryField = find.byKey(const Key('batch-category-0'));
    await tester.ensureVisible(categoryField);
    await tester.tap(categoryField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Верх').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('batch-add-save')));
    await tester.tap(find.byKey(const Key('batch-add-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.colors, <String>['#FFFFFF']);
  });
}
