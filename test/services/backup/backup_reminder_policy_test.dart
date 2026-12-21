import 'package:dressee/data/preferences/backup_reminder_repository.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/backup/backup_reminder_policy.dart';
import 'package:flutter_test/flutter_test.dart';

WardrobeItem _item(String id, DateTime createdAt) => WardrobeItem(
  id: id,
  name: id,
  category: ItemCategory.top,
  colors: const <String>['#FFFFFF'],
  seasons: const <Season>{Season.summer},
  formality: Formality.casual,
  pattern: Pattern.solid,
  createdAt: createdAt,
);

void main() {
  final now = DateTime.utc(2026, 12, 21, 12);

  test('does not remind about an empty wardrobe', () {
    expect(
      BackupReminderPolicy.shouldShow(
        settings: const BackupReminderSettings(),
        items: const <WardrobeItem>[],
        now: now,
      ),
      isFalse,
    );
  });

  test('reminds when the backup is older than 14 days', () {
    final items = <WardrobeItem>[
      _item('old', now.subtract(const Duration(days: 30))),
    ];
    expect(
      BackupReminderPolicy.shouldShow(
        settings: BackupReminderSettings(
          lastBackupAt: now.subtract(const Duration(days: 15)),
        ),
        items: items,
        now: now,
      ),
      isTrue,
    );
    expect(
      BackupReminderPolicy.shouldShow(
        settings: BackupReminderSettings(
          lastBackupAt: now.subtract(const Duration(days: 13)),
        ),
        items: items,
        now: now,
      ),
      isFalse,
    );
  });

  test('uses the oldest item date when no backup was ever made', () {
    final oldItems = <WardrobeItem>[
      _item('recent', now.subtract(const Duration(days: 1))),
      _item('oldest', now.subtract(const Duration(days: 15))),
    ];
    final freshItems = <WardrobeItem>[
      _item('fresh', now.subtract(const Duration(days: 2))),
    ];

    expect(
      BackupReminderPolicy.shouldShow(
        settings: const BackupReminderSettings(),
        items: oldItems,
        now: now,
      ),
      isTrue,
    );
    expect(
      BackupReminderPolicy.shouldShow(
        settings: const BackupReminderSettings(),
        items: freshItems,
        now: now,
      ),
      isFalse,
    );
  });

  test('reminds after a noticeable number of items were added', () {
    final lastBackup = now.subtract(const Duration(days: 2));
    List<WardrobeItem> added(int count) => <WardrobeItem>[
      for (var i = 0; i < count; i++)
        _item('added-$i', now.subtract(Duration(hours: i + 1))),
    ];

    expect(
      BackupReminderPolicy.shouldShow(
        settings: BackupReminderSettings(lastBackupAt: lastBackup),
        items: added(4),
        now: now,
      ),
      isFalse,
    );
    expect(
      BackupReminderPolicy.shouldShow(
        settings: BackupReminderSettings(lastBackupAt: lastBackup),
        items: added(5),
        now: now,
      ),
      isTrue,
    );
  });

  test('an active snooze suppresses the reminder until it expires', () {
    final items = <WardrobeItem>[
      _item('old', now.subtract(const Duration(days: 30))),
    ];

    expect(
      BackupReminderPolicy.shouldShow(
        settings: BackupReminderSettings(
          snoozedUntil: now.add(const Duration(days: 1)),
        ),
        items: items,
        now: now,
      ),
      isFalse,
    );
    expect(
      BackupReminderPolicy.shouldShow(
        settings: BackupReminderSettings(
          snoozedUntil: now.subtract(const Duration(minutes: 1)),
        ),
        items: items,
        now: now,
      ),
      isTrue,
    );
  });
}
