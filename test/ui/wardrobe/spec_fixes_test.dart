import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Recognition that always fails, mimicking an unavailable cloud.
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

/// Repository whose save always fails.
class ThrowingSaveWardrobeRepository implements WardrobeRepository {
  final List<WardrobeItem> items = <WardrobeItem>[];

  @override
  Future<List<WardrobeItem>> getAll() async => List<WardrobeItem>.of(items);

  @override
  Future<WardrobeItem?> getById(String id) async => null;

  @override
  Future<void> save(WardrobeItem item) async {
    throw StateError('disk is full');
  }

  @override
  Future<void> delete(String id) async {}
}

/// Repository that saves the first item and fails on the second.
class FailingSecondSaveWardrobeRepository implements WardrobeRepository {
  final List<WardrobeItem> items = <WardrobeItem>[];
  int saveCalls = 0;

  @override
  Future<List<WardrobeItem>> getAll() async => List<WardrobeItem>.of(items);

  @override
  Future<WardrobeItem?> getById(String id) async => null;

  @override
  Future<void> save(WardrobeItem item) async {
    saveCalls += 1;
    if (saveCalls == 2) {
      throw StateError('disk is full');
    }
    items.add(item);
  }

  @override
  Future<void> delete(String id) async {}
}

Widget wrap(
  WardrobeRepository repository, {
  RecognitionService? recognition,
  Future<String?> Function()? photoPicker,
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

void main() {
  testWidgets('keeps the picked photo when recognition fails',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: ThrowingRecognitionService(),
        photoPicker: () async => '/photos/dress.jpg',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось определить цвет'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('add-item-name')), 'Платье');
    await tester.tap(find.byKey(const Key('add-item-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Платье').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.category, ItemCategory.dress);
    expect(saved.single.photoPath, '/photos/dress.jpg');
  });

  testWidgets('manual save failure shows a friendly message', (tester) async {
    final repository = ThrowingSaveWardrobeRepository();

    await tester.pumpWidget(
      wrap(repository, photoPicker: () async => '/photos/item.jpg'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-photo')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('add-item-name')), 'Платье');
    await tester.tap(find.byKey(const Key('add-item-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Платье').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось сохранить вещь'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('outfit save failure reports a save error, not recognition',
      (tester) async {
    final repository = FailingSecondSaveWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/photos/look.jpg': RecognitionResult(
          items: <RecognizedItem>[
            RecognizedItem(
              category: ItemCategory.top,
              colors: const <String>['#FFFFFF'],
              pattern: Pattern.solid,
              confidence: 0.9,
              suggestedName: 'Белая рубашка',
            ),
            RecognizedItem(
              category: ItemCategory.bottom,
              colors: const <String>['#2B4C7E'],
              pattern: Pattern.solid,
              confidence: 0.9,
              suggestedName: 'Синие джинсы',
            ),
          ],
          confidence: 0.9,
        ),
      },
    );

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: recognition,
        photoPicker: () async => '/photos/look.jpg',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-add-outfit-photo')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось сохранить вещи'), findsOneWidget);
    expect(find.text('Не удалось распознать образ'), findsNothing);
    expect(repository.items, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('wardrobe app bar fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(InMemoryWardrobeRepository()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
