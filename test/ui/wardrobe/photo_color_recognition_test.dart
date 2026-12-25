import 'dart:typed_data';

import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/dominant_color_extractor.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class ExtractedColorRecognitionService implements RecognitionService {
  ExtractedColorRecognitionService() {
    final pixels = BytesBuilder(copy: false);
    for (var index = 0; index < 100; index++) {
      pixels.add(<int>[0x1E, 0x8E, 0x3E, 0xFF]);
    }
    _colors = const DominantColorExtractor()
        .extract(pixels.toBytes(), width: 10, height: 10)
        .colors;
  }

  late final List<String> _colors;

  RecognitionResult _result() => RecognitionResult(
    items: <RecognizedItem>[
      RecognizedItem(
        category: ItemCategory.top,
        colors: _colors,
        pattern: Pattern.solid,
        confidence: 0.9,
        suggestedName: 'Top',
      ),
    ],
    confidence: 0.9,
  );

  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async => _result();

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async =>
      _result();
}

void main() {
  testWidgets('prefills the recognized color and saves the manual correction', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: repository,
          recognition: ExtractedColorRecognitionService(),
          photoPicker: () async => '/photos/green_item.png',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(find.text('#1E8E3E'), findsOneWidget);
    expect(find.text('Выберите категорию'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('add-item-name')),
      'Зелёная вещь',
    );
    await tester.tap(find.byKey(const Key('add-item-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Верх').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('add-item-color')), '#000000');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.colors, <String>['#000000']);
    expect(saved.single.photoPath, '/photos/green_item.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'batch drafts let the user correct recognized colors and pattern',
    (tester) async {
      final repository = InMemoryWardrobeRepository();
      final recognition = StubRecognitionService(
        overrides: <String, RecognitionResult>{
          '/cache/dress.jpg': RecognitionResult(
            items: <RecognizedItem>[
              RecognizedItem(
                category: ItemCategory.dress,
                colors: const <String>['#7A1F2B'],
                pattern: Pattern.floral,
                confidence: 0.9,
                suggestedName: 'Платье',
              ),
            ],
            confidence: 0.9,
          ),
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WardrobeScreen(
            repository: repository,
            recognition: recognition,
            multiPhotoPicker: () async => <String>['/cache/dress.jpg'],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('wardrobe-batch-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('batch-add-pick')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('batch-details-0')));
      await tester.pumpAndSettle();
      expect(find.text('#7A1F2B'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('batch-color-0')),
        '#112233, #445566',
      );
      await tester.tap(find.byKey(const Key('batch-pattern-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Однотонный').last);
      await tester.pumpAndSettle();

      final categoryField = find.byKey(const Key('batch-category-0'));
      await tester.ensureVisible(categoryField);
      await tester.tap(categoryField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Платье').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('batch-add-save')));
      await tester.tap(find.byKey(const Key('batch-add-save')));
      await tester.pumpAndSettle();

      final saved = await repository.getAll();
      expect(saved, hasLength(1));
      expect(saved.single.colors, <String>['#112233', '#445566']);
      expect(saved.single.pattern, Pattern.solid);
    },
  );

  testWidgets('does not invent a name or category from the photo path', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/photos/shirt.jpg': RecognitionResult(
          items: <RecognizedItem>[
            RecognizedItem(
              category: ItemCategory.top,
              colors: const <String>['#FFFFFF'],
              pattern: Pattern.solid,
              confidence: 0.9,
              suggestedName: 'Dress',
            ),
          ],
          confidence: 0.9,
        ),
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: repository,
          recognition: recognition,
          photoPicker: () async => '/photos/shirt.jpg',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    final nameField = tester.widget<TextField>(
      find.byKey(const Key('add-item-name')),
    );
    expect(nameField.controller?.text, isEmpty);
    expect(find.text('#FFFFFF'), findsOneWidget);
    expect(find.text('Выберите категорию'), findsOneWidget);
  });

  testWidgets('batch draft rejects a malformed color', (tester) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/cache/dress.jpg': RecognitionResult(
          items: <RecognizedItem>[
            RecognizedItem(
              category: ItemCategory.dress,
              colors: const <String>['#7A1F2B'],
              pattern: Pattern.solid,
              confidence: 0.9,
              suggestedName: 'Платье',
            ),
          ],
          confidence: 0.9,
        ),
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: WardrobeScreen(
          repository: repository,
          recognition: recognition,
          multiPhotoPicker: () async => <String>['/cache/dress.jpg'],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-batch-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-add-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-details-0')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('batch-color-0')), 'red');
    await tester.tap(find.byKey(const Key('batch-category-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Платье').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('batch-add-save')));
    await tester.tap(find.byKey(const Key('batch-add-save')));
    await tester.pumpAndSettle();

    expect(find.text('Формат: #RRGGBB'), findsOneWidget);
    expect(await repository.getAll(), isEmpty);
  });
}
