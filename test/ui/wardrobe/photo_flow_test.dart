import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/photo_picker.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

PhotoPicker pickerFor(String? path) => () async => path;

RecognizedItem recognizedItem({
  ItemCategory category = ItemCategory.dress,
  List<String> colors = const <String>['#7A1F2B'],
  Pattern pattern = Pattern.solid,
  String? suggestedName = 'Летнее платье',
}) {
  return RecognizedItem(
    category: category,
    colors: colors,
    pattern: pattern,
    confidence: 0.9,
    suggestedName: suggestedName,
  );
}

RecognitionResult resultWith(List<RecognizedItem> items) {
  return RecognitionResult(items: items, confidence: 0.9);
}

Widget wrap(
  WardrobeRepository repository, {
  RecognitionService? recognition,
  PhotoPicker? photoPicker,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(
      repository: repository,
      recognition: recognition,
      photoPicker: photoPicker,
    ),
  );
}

/// Recognition service that always fails, mimicking an unavailable cloud.
class ThrowingRecognitionService implements RecognitionService {
  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    throw StateError('recognition offline');
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    throw StateError('recognition offline');
  }
}

void main() {
  testWidgets('prefills the color from a photo and saves manual fields',
      (tester) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/photos/dress.jpg': resultWith(<RecognizedItem>[
          recognizedItem(pattern: Pattern.floral),
        ]),
      },
    );

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: recognition,
        photoPicker: pickerFor('/photos/dress.jpg'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add-item-photo')), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    // Only the color is prefilled; category, name and pattern are manual.
    expect(find.text('Летнее платье'), findsNothing);
    expect(find.text('#7A1F2B'), findsOneWidget);
    expect(find.text('Выберите категорию'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('add-item-name')),
      'Платье в цветочки',
    );
    await tester.tap(find.byKey(const Key('add-item-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Платье').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Платье в цветочки');
    expect(saved.single.category, ItemCategory.dress);
    expect(saved.single.colors, <String>['#7A1F2B']);
    expect(saved.single.pattern, Pattern.solid);
    expect(saved.single.photoPath, '/photos/dress.jpg');

    expect(find.byKey(const Key('add-item-name')), findsNothing);
    expect(find.text('Платье в цветочки'), findsOneWidget);
  });

  testWidgets('adds a whole outfit from one photo', (tester) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/photos/look.jpg': resultWith(<RecognizedItem>[
          recognizedItem(
            category: ItemCategory.top,
            colors: const <String>['#FFFFFF'],
            suggestedName: 'Белая рубашка',
          ),
          recognizedItem(
            category: ItemCategory.bottom,
            colors: const <String>['#2B4C7E'],
            suggestedName: 'Синие джинсы',
          ),
        ]),
      },
    );

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: recognition,
        photoPicker: pickerFor('/photos/look.jpg'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-outfit-photo')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(2));
    expect(
      saved.map((item) => item.category).toSet(),
      <ItemCategory>{ItemCategory.top, ItemCategory.bottom},
    );
    expect(
      saved.every((item) => item.photoPath == '/photos/look.jpg'),
      isTrue,
    );
    expect(
      saved.map((item) => item.name),
      containsAll(<String>['Белая рубашка', 'Синие джинсы']),
    );
    expect(find.text('Добавлено 2 вещей'), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-list')), findsOneWidget);
  });

  testWidgets('does nothing when the outfit picker returns null',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: StubRecognitionService(),
        photoPicker: pickerFor(null),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-outfit-photo')));
    await tester.pumpAndSettle();

    expect(await repository.getAll(), isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
  });

  testWidgets('does nothing when the item picker returns null',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: StubRecognitionService(),
        photoPicker: pickerFor(null),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(await repository.getAll(), isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
  });

  testWidgets(
      'shows a friendly error and keeps the sheet open when recognition fails',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: ThrowingRecognitionService(),
        photoPicker: pickerFor('/photos/dress.jpg'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(await repository.getAll(), isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('add-item-name')), findsOneWidget);
    expect(find.text('Не удалось определить цвет'), findsOneWidget);
  });

  testWidgets('outfit recognition failure shows an error without crashing',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: ThrowingRecognitionService(),
        photoPicker: pickerFor('/photos/look.jpg'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-outfit-photo')));
    await tester.pumpAndSettle();

    expect(await repository.getAll(), isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.text('Не удалось распознать образ'), findsOneWidget);
  });
}
