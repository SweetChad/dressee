import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/main.dart';
import 'package:dressee/services/backup/backup_file_service.dart';
import 'package:dressee/services/backup/backup_reminder_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeBackupFiles implements BackupFileService {
  List<int>? exportContents;

  @override
  Future<bool> exportBackup(Stream<List<int>> contents) async {
    final bytes = <int>[];
    await for (final chunk in contents) {
      bytes.addAll(chunk);
    }
    exportContents = bytes;
    return true;
  }

  @override
  Future<List<int>?> importBackup() async => null;
}

WardrobeItem _item(String id, DateTime createdAt) => WardrobeItem(
  id: id,
  name: 'Рубашка',
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: createdAt,
);

Widget _app({
  required WardrobeRepository wardrobe,
  required InMemoryPreferenceRepository preferences,
  BackupFileService? backupFiles,
}) {
  return DresseeApp(
    wardrobe: wardrobe,
    outfits: InMemoryOutfitRepository(),
    library: InMemoryLibraryRepository(),
    preferences: preferences,
    backupFiles: backupFiles,
  );
}

void main() {
  testWidgets('shows the backup banner for old data on app open', (
    tester,
  ) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        _item('old', DateTime.now().subtract(const Duration(days: 20))),
      ],
    );

    await tester.pumpWidget(
      _app(wardrobe: wardrobe, preferences: InMemoryPreferenceRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('backup-reminder-banner')), findsOneWidget);
    expect(find.text('Сделайте резервную копию'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not show the banner for a small fresh wardrobe', (
    tester,
  ) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        _item('fresh', DateTime.now().subtract(const Duration(days: 1))),
      ],
    );

    await tester.pumpWidget(
      _app(wardrobe: wardrobe, preferences: InMemoryPreferenceRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);
  });

  testWidgets('dismiss hides the banner for the current session', (
    tester,
  ) async {
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        _item('old', DateTime.now().subtract(const Duration(days: 20))),
      ],
    );

    await tester.pumpWidget(
      _app(wardrobe: wardrobe, preferences: InMemoryPreferenceRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsOneWidget);

    await tester.tap(find.byKey(const Key('backup-reminder-dismiss')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.checkroom_outlined));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);
  });

  testWidgets('remind later persists a one-week snooze', (tester) async {
    final preferences = InMemoryPreferenceRepository();
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        _item('old', DateTime.now().subtract(const Duration(days: 20))),
      ],
    );

    await tester.pumpWidget(_app(wardrobe: wardrobe, preferences: preferences));
    await tester.pumpAndSettle();

    final before = DateTime.now();
    await tester.tap(find.byKey(const Key('backup-reminder-snooze')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);
    final settings = await preferences.getBackupReminderSettings();
    expect(settings.snoozedUntil, isNotNull);
    expect(
      settings.snoozedUntil!.isAfter(
        before.add(BackupReminderPolicy.snoozeDuration),
      ),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(wardrobe: wardrobe, preferences: preferences));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);

    await preferences.snoozeBackupReminder(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsOneWidget);
  });

  testWidgets('saving a backup hides and records the reminder', (tester) async {
    final preferences = InMemoryPreferenceRepository();
    final files = _FakeBackupFiles();
    final wardrobe = InMemoryWardrobeRepository(
      initialItems: <WardrobeItem>[
        _item('old', DateTime.now().subtract(const Duration(days: 20))),
      ],
    );

    await tester.pumpWidget(
      _app(wardrobe: wardrobe, preferences: preferences, backupFiles: files),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('backup-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('backup-export')));
    await tester.pumpAndSettle();

    expect(files.exportContents, isNotNull);
    expect(find.text('Резервная копия сохранена'), findsOneWidget);
    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);
    final settings = await preferences.getBackupReminderSettings();
    expect(settings.lastBackupAt, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _app(wardrobe: wardrobe, preferences: preferences, backupFiles: files),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('backup-reminder-banner')), findsNothing);
  });
}
