import 'package:dressee/data/data.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Recognition that returns a minimal result without overwriting the name.
class NoopRecognitionService implements RecognitionService {
  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    return RecognitionResult(
      items: <RecognizedItem>[
        RecognizedItem(
          category: ItemCategory.top,
          colors: const <String>['#1C1B1A'],
          pattern: Pattern.solid,
          confidence: 1,
        ),
      ],
      confidence: 1,
    );
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    return recognizeItem(imagePath);
  }
}

WardrobeItem buildItem({
  String id = 'item-1',
  String name = 'Белая рубашка',
  String? photoPath = '/photos/item.jpg',
  ItemCategory category = ItemCategory.top,
  List<String> colors = const <String>['#FFFFFF'],
  Set<Season> seasons = const <Season>{Season.winter, Season.summer},
  Formality formality = Formality.casual,
  Pattern pattern = Pattern.solid,
  List<String> tags = const <String>[],
}) {
  return WardrobeItem(
    id: id,
    name: name,
    category: category,
    colors: colors,
    seasons: seasons,
    formality: formality,
    pattern: pattern,
    photoPath: photoPath,
    createdAt: DateTime.utc(2026, 12, 14),
    tags: tags,
  );
}

Widget wrap(
  WardrobeRepository repository, {
  RecognitionService? recognition,
  Future<String?> Function()? photoPicker,
  Future<String?> Function()? cameraPicker,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(
      repository: repository,
      recognition: recognition ?? NoopRecognitionService(),
      photoPicker: photoPicker ?? () async => '/photos/item.jpg',
      cameraPicker: cameraPicker ?? () async => '/photos/camera.jpg',
    ),
  );
}

Future<void> openAddSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('wardrobe-add-button')));
  await tester.pumpAndSettle();
}

Future<void> pickPhoto(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('add-item-photo')));
  await tester.pumpAndSettle();
}

Future<void> pickCategory(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(const Key('add-item-category')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('blocks saving an item without a photo', (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();
    await openAddSheet(tester);

    await tester.enterText(find.byKey(const Key('add-item-name')), 'Платье');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    expect(await repository.getAll(), isEmpty);
    expect(find.text('Добавьте фото'), findsOneWidget);
    expect(find.byKey(const Key('add-item-name')), findsOneWidget);

    await pickPhoto(tester);
    await pickCategory(tester, 'Верх');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.photoPath, '/photos/item.jpg');
  });

  testWidgets('camera button uses the camera picker', (tester) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(
      wrap(
        repository,
        photoPicker: () async => '/photos/gallery.jpg',
        cameraPicker: () async => '/photos/camera.jpg',
      ),
    );
    await tester.pumpAndSettle();
    await openAddSheet(tester);

    await tester.tap(find.byKey(const Key('add-item-camera')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('add-item-name')), 'Снимок');
    await pickCategory(tester, 'Верх');
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    expect(saved.single.photoPath, '/photos/camera.jpg');
  });

  testWidgets('saves multiple colors, seasons, formality and tags', (
    tester,
  ) async {
    final repository = InMemoryWardrobeRepository();

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();
    await openAddSheet(tester);
    await pickPhoto(tester);

    await tester.enterText(find.byKey(const Key('add-item-name')), 'Рубашка');
    await pickCategory(tester, 'Верх');
    await tester.enterText(
      find.byKey(const Key('add-item-color')),
      '#FFFFFF, #2B4C7E',
    );

    await tester.ensureVisible(find.byKey(const Key('add-item-season-summer')));
    await tester.tap(find.byKey(const Key('add-item-season-summer')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('add-item-formality')));
    await tester.tap(find.byKey(const Key('add-item-formality')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Деловой').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('add-item-tags')),
      'базовый, офис',
    );
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getAll();
    expect(saved, hasLength(1));
    final item = saved.single;
    expect(item.colors, <String>['#FFFFFF', '#2B4C7E']);
    expect(item.seasons.contains(Season.summer), isFalse);
    expect(item.seasons.contains(Season.winter), isTrue);
    expect(item.formality, Formality.business);
    expect(item.tags, <String>['базовый', 'офис']);
  });

  testWidgets('edits an existing item and keeps its id and photo', (
    tester,
  ) async {
    final original = buildItem(name: 'Старая рубашка');
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[original],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-edit-item-1')));
    await tester.pumpAndSettle();

    final nameField = tester.widget<TextField>(
      find.byKey(const Key('add-item-name')),
    );
    expect(nameField.controller?.text, 'Старая рубашка');
    await tester.enterText(
      find.byKey(const Key('add-item-name')),
      'Новая рубашка',
    );
    await tester.tap(find.byKey(const Key('add-item-save')));
    await tester.pumpAndSettle();

    final items = await repository.getAll();
    expect(items, hasLength(1));
    expect(items.single.id, 'item-1');
    expect(items.single.name, 'Новая рубашка');
    expect(items.single.photoPath, '/photos/item.jpg');
  });

  testWidgets('deletes an item only after confirmation', (tester) async {
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[buildItem()],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-delete-item-1')));
    await tester.pumpAndSettle();
    expect(find.text('Удалить вещь?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wardrobe-delete-cancel')));
    await tester.pumpAndSettle();
    expect(await repository.getAll(), hasLength(1));

    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-delete-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wardrobe-delete-confirm')));
    await tester.pumpAndSettle();

    expect(await repository.getAll(), isEmpty);
    expect(find.byKey(const Key('wardrobe-empty')), findsOneWidget);
  });

  testWidgets('renders photo and tags in the wardrobe card', (tester) async {
    final repository = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        buildItem(
          seasons: const <Season>{Season.winter},
          formality: Formality.business,
          pattern: Pattern.floral,
          tags: const <String>['тёплое'],
        ),
      ],
    );

    await tester.pumpWidget(wrap(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wardrobe-photo-item-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wardrobe-item-item-1')));
    await tester.pumpAndSettle();
    expect(find.text('Цветочный'), findsOneWidget);
    expect(find.text('Деловой'), findsOneWidget);
    expect(find.text('Зима'), findsOneWidget);
    expect(find.text('тёплое'), findsOneWidget);
  });
}
