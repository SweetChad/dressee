import 'dart:convert';

import 'package:dressee/domain/models/models.dart';

import '../repositories/outfit_repository.dart';
import 'local_data_changes.dart';
import 'local_data_migrations.dart';
import 'local_storage.dart';
import 'local_storage_keys.dart';
import 'local_write_queue.dart';

/// An [OutfitRepository] that keeps a JSON array of outfits in [LocalStorage].
///
/// Every method loads the current snapshot, mutates it and writes it back, so
/// separate instances over the same storage observe each other's writes and
/// survive an application restart.
class LocalOutfitRepository implements OutfitRepository, BatchOutfitRepository {
  LocalOutfitRepository({
    required this.storage,
    this.schemaNotices,
    this.changes,
  });

  static const String storageKey = LocalStorageKeys.outfits;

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
      data.outfits[outfit.id] = outfit;
      await _persist(data);
    });
  }

  @override
  Future<void> delete(String id) {
    return runLocalWrite(storage, storageKey, () async {
      final data = await _load();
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

  Future<_OutfitData> _load() async {
    try {
      final decoded = await LocalDataMigrations.loadCurrent(
        storage: storage,
        key: storageKey,
        listDataset: true,
        migrations: LocalDataMigrations.listMigrations,
        notifier: schemaNotices,
      );
      if (decoded == null) {
        return _OutfitData();
      }
      final rawOutfits = decoded[LocalDataMigrations.itemsField];
      if (rawOutfits is! List) {
        return _OutfitData();
      }
      final data = _OutfitData();
      for (final element in rawOutfits) {
        if (element is! Map) {
          return _OutfitData();
        }
        final raw = Map<String, dynamic>.from(element);
        final outfit = Outfit.fromJson(raw);
        data.outfits[outfit.id] = outfit;
        data.rawRecords[outfit.id] = raw;
      }
      return data;
    } on UnsupportedSchemaVersionException {
      rethrow;
    } on Object catch (_) {
      return _OutfitData();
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
    await storage.write(storageKey, encoded);
    if (notify) {
      changes?.notifyChanged();
    }
  }
}

class _OutfitData {
  final Map<String, Outfit> outfits = <String, Outfit>{};
  final Map<String, Map<String, dynamic>> rawRecords =
      <String, Map<String, dynamic>>{};
}
