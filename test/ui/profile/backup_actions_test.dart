import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/backup/backup_file_service.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeBackupFiles implements BackupFileService {
  String? exportContents;
  String? importContents;
  bool exportResult = true;

  @override
  Future<bool> exportBackup(String contents) async {
    exportContents = contents;
    return exportResult;
  }

  @override
  Future<String?> importBackup() async => importContents;
}

WardrobeItem buildItem() => WardrobeItem(
  id: 'item-1',
  name: 'Рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: DateTime.utc(2026, 1, 2),
);

Widget wrap(
  LibraryRepository library, {
  BackupService? backupService,
  BackupFileService? files,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: ProfileScreen(
      library: library,
      backupService: backupService,
      backupFiles: files,
    ),
  );
}

BackupService backupServiceFor(LocalStorage storage) => BackupService(
  storage: storage,
  photos: const PassthroughPhotoBackupCodec(),
);

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('backup-menu')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hides backup actions when no backup service is provided',
      (tester) async {
    await tester.pumpWidget(wrap(InMemoryLibraryRepository()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('backup-menu')), findsNothing);
  });

  testWidgets('exports a JSON backup and confirms it was saved', (tester) async {
    final storage = InMemoryLocalStorage();
    final files = FakeBackupFiles();

    await tester.pumpWidget(
      wrap(
        InMemoryLibraryRepository(),
        backupService: backupServiceFor(storage),
        files: files,
      ),
    );
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('backup-export')));
    await tester.pumpAndSettle();

    expect(files.exportContents, isNotNull);
    expect(files.exportContents, contains('"format": "dressee-backup"'));
    expect(find.text('Резервная копия сохранена'), findsOneWidget);
  });

  testWidgets('imports a backup after confirmation and replaces wardrobe data',
      (tester) async {
    final sourceStorage = InMemoryLocalStorage();
    await LocalWardrobeRepository(storage: sourceStorage).save(buildItem());
    final archive = await backupServiceFor(sourceStorage).exportJson();

    final targetStorage = InMemoryLocalStorage();
    final files = FakeBackupFiles()..importContents = archive;
    await tester.pumpWidget(
      wrap(
        InMemoryLibraryRepository(),
        backupService: backupServiceFor(targetStorage),
        files: files,
      ),
    );
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('backup-import')));
    await tester.pumpAndSettle();

    expect(find.text('Заменить локальные данные?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('backup-import-confirm')));
    await tester.pumpAndSettle();

    final items = await LocalWardrobeRepository(storage: targetStorage).getAll();
    expect(items, hasLength(1));
    expect(items.single.name, 'Рубашка');
    expect(find.text('Импортировано: 1 вещей, 0 образов'), findsOneWidget);
  });

  testWidgets('rejects a file from another format without a confirmation dialog',
      (tester) async {
    final files = FakeBackupFiles()
      ..importContents = '{"format":"other","version":1}';

    await tester.pumpWidget(
      wrap(
        InMemoryLibraryRepository(),
        backupService: backupServiceFor(InMemoryLocalStorage()),
        files: files,
      ),
    );
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('backup-import')));
    await tester.pumpAndSettle();

    expect(find.text('Это не резервная копия dressee'), findsOneWidget);
    expect(find.text('Заменить локальные данные?'), findsNothing);
  });

  testWidgets('keeps the data when the user cancels import', (tester) async {
    final sourceStorage = InMemoryLocalStorage();
    await LocalWardrobeRepository(storage: sourceStorage).save(buildItem());
    final archive = await backupServiceFor(sourceStorage).exportJson();
    final targetStorage = InMemoryLocalStorage();
    final files = FakeBackupFiles()..importContents = archive;

    await tester.pumpWidget(
      wrap(
        InMemoryLibraryRepository(),
        backupService: backupServiceFor(targetStorage),
        files: files,
      ),
    );
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('backup-import')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(
      await LocalWardrobeRepository(storage: targetStorage).getAll(),
      isEmpty,
    );
  });
}
