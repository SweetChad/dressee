import 'dart:convert';

import 'package:dressee/domain/models/models.dart';

import '../repositories/outfit_repository.dart';
import 'local_data_changes.dart';
import 'local_data_migrations.dart';
import 'local_record_quarantine.dart';
import 'local_storage.dart';
import 'local_storage_keys.dart';
import 'local_write_queue.dart';

/// An [OutfitRepository] that keeps a JSON array of outfits in [LocalStorage].
///
/// Every method loads the current snapshot, mutates it and writes it back, so
/// separate instances over the same storage observe each other's writes and
/// survive an application restart.
///
/// Records are parsed one by one: unparseable records are moved to a separate
/// quarantine key while valid ones stay available. If the stored value cannot
/// be read at all, the repository switches to read-only mode and refuses to
/// overwrite it.
class LocalOutfitRepository implements OutfitRepository, BatchOutfitRepository {
  LocalOutfitRepository({
    required this.storage,
    this.schemaNotices,
    this.changes,
  });

  static const String storageKey = LocalStorageKeys.outfits;
  static const String quarantineKey = '$storageKey.quarantine';

  final LocalStorage storage;
  final SchemaVersionNotifier? schemaNotices;
  final LocalDataChanges? changes;

  @override
  Future<List<Outfit>> getAll() {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      final sorted = data.outfits.values.toList()
        ..sort((a, b) {
          final byDate = a.createdAt.compareTo(b.createdAt);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });
      return List<Outfit>.unmodifiable(sorted);
    });
  }

  @override
  Future<Outfit?> getById(String id) {
    return runLocalWrite(storage, storageKey, () async {
      return (await _load()).outfits[id];
    });
  }

  @override
  Future<void> save(Outfit outfit) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      _ensureWritable(data);
      data.outfits[outfit.id] = outfit;
      await _persist(data);
    });
  }

  @override
  Future<void> delete(String id) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      _ensureWritable(data);
      if (data.outfits.remove(id) == null) {
        return;
      }
      data.rawRecords.remove(id);
      await _persist(data);
    });
  }

  @override
  Future<void> markShown(String id, DateTime shownAt) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      _ensureWritable(data);
      final outfit = data.outfits[id];
      if (outfit == null) {
        throw StateError('Outfit with id "$id" was not found');
      }
      data.outfits[id] = outfit.copyWith(lastShownAt: shownAt);
      await _persist(data, notify: false);
    });
  }

  @override
  Future<void> saveMany(Iterable<Outfit> outfits) {
    final batch = outfits.toList(growable: false);
    if (batch.isEmpty) {
      return Future<void>.value();
    }
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
      _ensureWritable(data);
      for (final outfit in batch) {
        data.outfits[outfit.id] = outfit;
      }
      await _persist(data);
    });
  }

  @override
  Future<void> markManyShown(Iterable<String> ids, DateTime shownAt) {
    final uniqueIds = ids.toSet();
    return runLocalWrite(storage, storageKey, () async {
      if (uniqueIds.isEmpty) {
        return;
      }
      final data = await _load();
      _ensureWritable(data);
      var changed = false;
      for (final id in uniqueIds) {
        final outfit = data.outfits[id];
        if (outfit == null) {
          continue;
        }
        data.outfits[id] = outfit.copyWith(lastShownAt: shownAt);
        changed = true;
      }
      if (changed) {
        await _persist(data, notify: false);
      }
    });
  }

  void _ensureWritable(_OutfitData data) {
    if (data.readOnly) {
      throw const LocalStorageReadOnlyException(storageKey);
    }
  }

  Future<_OutfitData> _load() async {
    try {
      final storedRaw = await storage.read(storageKey);
      final hasStoredContent = storedRaw != null && storedRaw.trim().isNotEmpty;
      final decoded = await LocalDataMigrations.loadCurrent(
        storage: storage,
        key: storageKey,
        listDataset: true,
        migrations: LocalDataMigrations.listMigrations,
        notifier: schemaNotices,
      );
      if (decoded == null) {
        return hasStoredContent ? _OutfitData(readOnly: true) : _OutfitData();
      }
      final rawOutfits = decoded[LocalDataMigrations.itemsField];
      if (rawOutfits is! List) {
        return _OutfitData(readOnly: true);
      }
      final data = _OutfitData();
      for (final element in rawOutfits) {
        if (element is! Map) {
          data.broken.add(
            QuarantinedLocalRecord(dataset: 'items', raw: element),
          );
          continue;
        }
        final raw = Map<String, dynamic>.from(element);
        try {
          final outfit = Outfit.fromJson(raw);
          data.outfits[outfit.id] = outfit;
          data.rawRecords[outfit.id] = raw;
        } on Object catch (_) {
          data.broken.add(QuarantinedLocalRecord(dataset: 'items', raw: raw));
        }
      }
      if (data.broken.isNotEmpty) {
        try {
          await LocalRecordQuarantine.record(storage, storageKey, data.broken);
        } on Object catch (_) {
          // Broken records remain in the main value and are retried on save.
        }
      }
      return data;
    } on UnsupportedSchemaVersionException {
      rethrow;
    } on Object catch (_) {
      return _OutfitData(readOnly: true);
    }
  }

  Future<void> _persist(_OutfitData data, {bool notify = true}) async {
    final records = data.outfits.values
        .map((outfit) {
          final raw = data.rawRecords[outfit.id];
          final json = outfit.toJson();
          return raw == null ? json : <String, dynamic>{...raw, ...json};
        })
        .toList(growable: false);
    final encoded = jsonEncode(<String, dynamic>{
      LocalDataMigrations.versionField: LocalDataMigrations.currentVersion,
      LocalDataMigrations.itemsField: records,
    });
    if (data.broken.isNotEmpty) {
      await LocalRecordQuarantine.record(storage, storageKey, data.broken);
    }
    await storage.write(storageKey, encoded);
    if (notify) {
      changes?.notifyChanged();
    }
  }
}

class _OutfitData {
  _OutfitData({this.readOnly = false});

  final bool readOnly;
  final Map<String, Outfit> outfits = <String, Outfit>{};
  final Map<String, Map<String, dynamic>> rawRecords =
      <String, Map<String, dynamic>>{};
  final List<QuarantinedLocalRecord> broken = <QuarantinedLocalRecord>[];
}
