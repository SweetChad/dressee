import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ThrowingRecognition implements RecognitionService {
  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    throw StateError('recognition offline');
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    throw StateError('recognition offline');
  }
}

Widget _wrap(
  WardrobeRepository repository, {
  RecognitionService? recognition,
  Future<String?> Function()? photoPicker,
  Future<List<String>> Function()? multiPhotoPicker,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(
      repository: repository,
      recognition: recognition,
      photoPicker: photoPicker,
      multiPhotoPicker: multiPhotoPicker,
    ),
  );
}

StubRecognitionService _stubWithDressOverride() {
  return StubRecognitionService(
    overrides: <String, RecognitionResult>{
      '/photos/dress.jpg': RecognitionResult(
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
}

Future<void> _selectCategory(
  WidgetTester tester,
  String fieldKey,
  String label,
) async {
  await tester.tap(find.byKey(Key(fieldKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('add item photo action promises only color detection', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      _wrap(
        repository,
        recognition: _ThrowingRecognition(),
        photoPicker: () async => '/photos/dress.jpg',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();

    expect(find.text('Определить цвет'), findsOneWidget);
    expect(find.text('Заполнить по фото'), findsNothing);

    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось определить цвет'), findsOneWidget);
    expect(find.text('Не удалось распознать фото'), findsNothing);
  });

  testWidgets('add item prefills only color and requires a manual category', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      _wrap(
        repository,
        recognition: _stubWithDressOverride(),
        photoPicker: () async => '/photos/dress.jpg',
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
    expect(find.text('#7A1F2B'), findsOneWidget);
    expect(find.text('Выберите категорию'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('add-item-name')), 'Платье');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    expect(find.text('Выберите категорию'), findsWidgets);
    expect(await repository.getAll(), isEmpty);

    await _selectCategory(tester, 'add-item-category', 'Платье');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Платье');
    expect(saved.single.category, ItemCategory.dress);
    expect(saved.single.colors, <String>['#7A1F2B']);
    expect(saved.single.pattern, Pattern.solid);
  });

  testWidgets('batch draft prefills only color and requires a manual category', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      _wrap(
        repository,
        recognition: _stubWithDressOverride(),
        multiPhotoPicker: () async => <String>['/photos/dress.jpg'],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-batch-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-add-pick')));
    await tester.pumpAndSettle();

    final nameField = tester.widget<TextField>(
      find.byKey(const Key('batch-name-0')),
    );
    expect(nameField.controller?.text, 'Вещь 1');
    expect(find.text('Выберите категорию'), findsOneWidget);

    await tester.tap(find.byKey(const Key('batch-details-0')));
    await tester.pumpAndSettle();
    expect(find.text('#7A1F2B'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('batch-add-save')));
    await tester.tap(find.byKey(const Key('batch-add-save')));
    await tester.pumpAndSettle();

    expect(find.text('Выберите категорию у каждой вещи'), findsOneWidget);
    expect(await repository.getAll(), isEmpty);

    await _selectCategory(tester, 'batch-category-0', 'Платье');
    await tester.ensureVisible(find.byKey(const Key('batch-add-save')));
    await tester.tap(find.byKey(const Key('batch-add-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Вещь 1');
    expect(saved.single.category, ItemCategory.dress);
    expect(saved.single.colors, <String>['#7A1F2B']);
    expect(saved.single.pattern, Pattern.solid);
  });
}
