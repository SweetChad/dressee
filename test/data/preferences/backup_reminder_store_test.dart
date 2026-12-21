import 'package:dressee/data/local/in_memory_local_storage.dart';
import 'package:dressee/data/preferences/in_memory_preference_repository.dart';
import 'package:dressee/data/preferences/local_preference_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalPreferenceRepository backup reminder settings', () {
    test('persists the last backup time across repository instances', () async {
      final storage = InMemoryLocalStorage();
      final at = DateTime.utc(2026, 12, 20, 9, 30);
      await LocalPreferenceRepository(storage: storage).recordBackupCreated(at);

      final loaded = await LocalPreferenceRepository(storage: storage)
          .getBackupReminderSettings();

      expect(loaded.lastBackupAt, at);
      expect(loaded.snoozedUntil, isNull);
      expect(
        await storage.read(LocalPreferenceRepository.backupReminderKey),
        contains('"lastBackupAt"'),
      );
    });

    test(
      'snooze keeps the last backup time and a new backup clears it',
      () async {
        final storage = InMemoryLocalStorage();
        final repository = LocalPreferenceRepository(storage: storage);
        final backupAt = DateTime.utc(2026, 12, 10);
        final snoozedUntil = DateTime.utc(2026, 12, 21);

        await repository.recordBackupCreated(backupAt);
        await repository.snoozeBackupReminder(snoozedUntil);
        final snoozed = await repository.getBackupReminderSettings();
        expect(snoozed.lastBackupAt, backupAt);
        expect(snoozed.snoozedUntil, snoozedUntil);

        final nextBackup = DateTime.utc(2026, 12, 22);
        await repository.recordBackupCreated(nextBackup);
        final recorded = await repository.getBackupReminderSettings();
        expect(recorded.lastBackupAt, nextBackup);
        expect(recorded.snoozedUntil, isNull);
      },
    );

    test('corrupt reminder settings fall back to defaults', () async {
      final storage = InMemoryLocalStorage();
      await storage.write(
        LocalPreferenceRepository.backupReminderKey,
        '{not json',
      );
      final repository = LocalPreferenceRepository(storage: storage);

      final settings = await repository.getBackupReminderSettings();
      expect(settings.lastBackupAt, isNull);
      expect(settings.snoozedUntil, isNull);

      await repository.recordBackupCreated(DateTime.utc(2026, 12, 20));
      final saved = await repository.getBackupReminderSettings();
      expect(saved.lastBackupAt, DateTime.utc(2026, 12, 20));
    });

    test('ignores non-string dates in reminder settings', () async {
      final storage = InMemoryLocalStorage();
      await storage.write(
        LocalPreferenceRepository.backupReminderKey,
        '{"lastBackupAt":123,"snoozedUntil":"not-a-date"}',
      );
      final settings = await LocalPreferenceRepository(storage: storage)
          .getBackupReminderSettings();

      expect(settings.lastBackupAt, isNull);
      expect(settings.snoozedUntil, isNull);
    });

    test(
      'feedback storage stays a plain list alongside reminder settings',
      () async {
        final storage = InMemoryLocalStorage();
        final repository = LocalPreferenceRepository(storage: storage);

        await repository.recordBackupCreated(DateTime.utc(2026, 12, 20));

        expect(await repository.getAll(), isEmpty);
        expect(
          await storage.read(LocalPreferenceRepository.storageKey),
          isNull,
        );
        expect(
          await storage.read(LocalPreferenceRepository.backupReminderKey),
          isNotNull,
        );
      },
    );
  });

  test('InMemoryPreferenceRepository stores reminder settings', () async {
    final repository = InMemoryPreferenceRepository();
    final backupAt = DateTime.utc(2026, 12, 20);
    final until = DateTime.utc(2026, 12, 27);

    await repository.recordBackupCreated(backupAt);
    await repository.snoozeBackupReminder(until);
    final snoozed = await repository.getBackupReminderSettings();
    expect(snoozed.lastBackupAt, backupAt);
    expect(snoozed.snoozedUntil, until);

    final next = DateTime.utc(2026, 12, 28);
    await repository.recordBackupCreated(next);
    final recorded = await repository.getBackupReminderSettings();
    expect(recorded.lastBackupAt, next);
    expect(recorded.snoozedUntil, isNull);
  });
}
