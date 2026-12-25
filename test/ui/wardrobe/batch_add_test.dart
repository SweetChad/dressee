import 'package:dressee/data/data.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class MappingPhotoStorage implements PhotoStorage {
  MappingPhotoStorage(this.paths);

  final Map<String, String> paths;
  final List<String> persistedSources = <String>[];

  @override
  Future<String> persist(String sourcePath) async {
    persistedSources.add(sourcePath);
    return paths[sourcePath] ?? sourcePath;
  }
}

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

class ThrowingSaveWardrobeRepository implements WardrobeRepository {
  @override
  Future<List<WardrobeItem>> getAll() async => const <WardrobeItem>[];

  @override
  Future<WardrobeItem?> getById(String id) async => null;

  @override
  Future<void> save(WardrobeItem item) async {
    throw StateError('disk is full');
  }

  @override
  Future<void> delete(String id) async {}
}

RecognizedItem recognized({
  required ItemCategory category,
  required String name,
  List<String> colors = const <String>['#1C1B1A'],
  Pattern pattern = Pattern.solid,
}) {
  return RecognizedItem(
    category: category,
    colors: colors,
    pattern: pattern,
    confidence: 0.9,
    suggestedName: name,
  );
}

RecognitionResult resultWith(RecognizedItem item) {
  return RecognitionResult(items: <RecognizedItem>[item], confidence: 0.9);
}

Widget wrap(
  WardrobeRepository repository, {
  RecognitionService? recognition,
  Future<List<String>> Function()? multiPhotoPicker,
  PhotoStorage? photoStorage,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(
      repository: repository,
      recognition: recognition,
      multiPhotoPicker: multiPhotoPicker,
      photoStorage: photoStorage,
    ),
  );
}

Future<void> openBatch(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('wardrobe-batch-button')));
  await tester.pumpAndSettle();
}

Future<void> pickBatchPhotos(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('batch-add-pick')));
  await tester.pumpAndSettle();
}

Future<void> saveBatch(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('batch-add-save')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('batch-add-save')));
  await tester.pumpAndSettle();
}

Future<void> selectBatchCategory(
  WidgetTester tester,
  int index,
  String label,
) async {
  final field = find.byKey(Key('batch-category-$index'));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('adds several photos with determined colors and manual fields',
      (tester) async {
    final repository = InMemoryWardrobeRepository();
    final storage = MappingPhotoStorage(<String, String>{
      '/cache/dress.jpg': '/durable/dress.jpg',
      '/cache/jeans.jpg': '/durable/jeans.jpg',
      '/cache/boots.jpg': '/durable/boots.jpg',
    });
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/cache/dress.jpg': resultWith(
          recognized(
            category: ItemCategory.dress,
            name: 'Платье',
            colors: const <String>['#7A1F2B'],
            pattern: Pattern.floral,
          ),
        ),
        '/cache/jeans.jpg': resultWith(
          recognized(
            category: ItemCategory.bottom,
            name: 'Джинсы',
            colors: const <String>['#2B4C7E'],
          ),
        ),
        '/cache/boots.jpg': resultWith(
          recognized(category: ItemCategory.shoes, name: 'Ботинки'),
        ),
      },
    );

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: recognition,
        multiPhotoPicker: () async => <String>[
          '/cache/dress.jpg',
          '/cache/jeans.jpg',
          '/cache/boots.jpg',
        ],
        photoStorage: storage,
      ),
    );
    await tester.pumpAndSettle();

    await openBatch(tester);
    expect(find.text('Быстрое добавление'), findsOneWidget);

    await pickBatchPhotos(tester);

    expect(find.byKey(const Key('batch-name-0')), findsOneWidget);
    expect(find.byKey(const Key('batch-name-1')), findsOneWidget);
    expect(find.byKey(const Key('batch-name-2')), findsOneWidget);
    expect(find.text('Выберите категорию'), findsNWidgets(3));

    await tester.enterText(
      find.byKey(const Key('batch-name-0')),
      'Летнее платье',
    );
    await tester.enterText(find.byKey(const Key('batch-name-1')), 'Джинсы');
    await tester.enterText(find.byKey(const Key('batch-name-2')), 'Ботинки');
    await selectBatchCategory(tester, 0, 'Платье');
    await selectBatchCategory(tester, 1, 'Верх');
    await selectBatchCategory(tester, 2, 'Обувь');

    await saveBatch(tester);

    final saved = await repository.getAll();
    expect(saved, hasLength(3));
    expect(storage.persistedSources, <String>[
      '/cache/dress.jpg',
      '/cache/jeans.jpg',
      '/cache/boots.jpg',
    ]);

    final dress = saved.singleWhere((item) => item.photoPath == '/durable/dress.jpg');
    expect(dress.name, 'Летнее платье');
    expect(dress.category, ItemCategory.dress);
    expect(dress.colors, <String>['#7A1F2B']);
    expect(dress.pattern, Pattern.solid);
    expect(dress.seasons, Season.values.toSet());
    expect(dress.formality, Formality.casual);

    final jeans = saved.singleWhere((item) => item.photoPath == '/durable/jeans.jpg');
    expect(jeans.name, 'Джинсы');
    expect(jeans.category, ItemCategory.top);
    expect(jeans.colors, <String>['#2B4C7E']);

    final boots = saved.singleWhere((item) => item.photoPath == '/durable/boots.jpg');
    expect(boots.name, 'Ботинки');
    expect(boots.category, ItemCategory.shoes);

    expect(find.text('Добавлено 3 вещей'), findsOneWidget);
    expect(find.byKey(const Key('wardrobe-list')), findsOneWidget);
  });

  testWidgets('an empty selection keeps the sheet open and explains what to do',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(repository, multiPhotoPicker: () async => <String>[]),
    );
    await tester.pumpAndSettle();

    await openBatch(tester);
    await pickBatchPhotos(tester);
    await saveBatch(tester);

    expect(find.text('Добавьте хотя бы одно фото'), findsOneWidget);
    expect(find.byKey(const Key('batch-add-pick')), findsOneWidget);
    expect(await repository.getAll(), isEmpty);
  });

  testWidgets('blocks saving a draft without a name', (tester) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/cache/dress.jpg': resultWith(
          recognized(category: ItemCategory.dress, name: 'Платье'),
        ),
      },
    );

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: recognition,
        multiPhotoPicker: () async => <String>['/cache/dress.jpg'],
      ),
    );
    await tester.pumpAndSettle();

    await openBatch(tester);
    await pickBatchPhotos(tester);
    await tester.enterText(find.byKey(const Key('batch-name-0')), '   ');
    await saveBatch(tester);

    expect(find.text('Укажите название у каждой вещи'), findsOneWidget);
    expect(find.byKey(const Key('batch-name-0')), findsOneWidget);
    expect(await repository.getAll(), isEmpty);
  });

  testWidgets('keeps a photo with fallback fields when recognition fails',
      (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: ThrowingRecognitionService(),
        multiPhotoPicker: () async => <String>['/cache/item.jpg'],
      ),
    );
    await tester.pumpAndSettle();

    await openBatch(tester);
    await pickBatchPhotos(tester);

    expect(find.text('Вещь 1'), findsWidgets);
    expect(find.text('Выберите категорию'), findsOneWidget);

    await selectBatchCategory(tester, 0, 'Верх');
    await saveBatch(tester);

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Вещь 1');
    expect(saved.single.category, ItemCategory.top);
    expect(saved.single.colors, <String>['#1C1B1A']);
    expect(saved.single.photoPath, '/cache/item.jpg');
  });

  testWidgets('removes a draft before saving', (tester) async {
    final repository = InMemoryWardrobeRepository();
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/cache/one.jpg': resultWith(
          recognized(category: ItemCategory.top, name: 'Рубашка'),
        ),
        '/cache/two.jpg': resultWith(
          recognized(category: ItemCategory.bottom, name: 'Джинсы'),
        ),
      },
    );

    await tester.pumpWidget(
      wrap(
        repository,
        recognition: recognition,
        multiPhotoPicker: () async => <String>[
          '/cache/one.jpg',
          '/cache/two.jpg',
        ],
      ),
    );
    await tester.pumpAndSettle();

    await openBatch(tester);
    await pickBatchPhotos(tester);
    await tester.tap(find.byKey(const Key('batch-remove-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('batch-name-0')), findsOneWidget);
    expect(find.byKey(const Key('batch-name-1')), findsNothing);

    await tester.enterText(find.byKey(const Key('batch-name-0')), 'Джинсы');
    await selectBatchCategory(tester, 0, 'Низ');
    await saveBatch(tester);

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Джинсы');
    expect(saved.single.category, ItemCategory.bottom);
  });

  testWidgets('reports a save failure without crashing', (tester) async {
    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/cache/dress.jpg': resultWith(
          recognized(category: ItemCategory.dress, name: 'Платье'),
        ),
      },
    );

    await tester.pumpWidget(
      wrap(
        ThrowingSaveWardrobeRepository(),
        recognition: recognition,
        multiPhotoPicker: () async => <String>['/cache/dress.jpg'],
      ),
    );
    await tester.pumpAndSettle();

    await openBatch(tester);
    await pickBatchPhotos(tester);
    await selectBatchCategory(tester, 0, 'Платье');
    await saveBatch(tester);

    expect(find.text('Не удалось сохранить вещи'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a narrow phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final recognition = StubRecognitionService(
      overrides: <String, RecognitionResult>{
        '/cache/coat.jpg': resultWith(
          recognized(category: ItemCategory.outerwear, name: 'Верхняя одежда'),
        ),
      },
    );

    await tester.pumpWidget(
      wrap(
        InMemoryWardrobeRepository(),
        recognition: recognition,
        multiPhotoPicker: () async => <String>['/cache/coat.jpg'],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await openBatch(tester);
    await pickBatchPhotos(tester);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('batch-details-0')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
