import 'dart:convert';

import 'local_storage.dart';

/// One raw record that could not be parsed and was moved to quarantine.
class QuarantinedLocalRecord {
  const QuarantinedLocalRecord({required this.dataset, required this.raw});

  /// Dataset inside the main value: `items`, `favorites` or `history`.
  final String dataset;

  /// Original decoded JSON value, kept unchanged.
  final Object? raw;

  String get fingerprint => jsonEncode(<Object?>[dataset, raw]);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'dataset': dataset,
    'raw': raw,
  };
}

/// Dedicated storage key that keeps unparseable records without losing them.
///
/// The quarantine lives next to the main key (`<key>.quarantine`) and is never
/// included in the backup archive format.
abstract final class LocalRecordQuarantine {
  static const int formatVersion = 1;
  static const String keySuffix = '.quarantine';
  static const String versionField = 'schemaVersion';
  static const String recordsField = 'records';
  static const String datasetField = 'dataset';
  static const String rawField = 'raw';
  static const String unreadableDataset = 'unreadable_quarantine';

  static String keyFor(String storageKey) => '$storageKey$keySuffix';

  static Future<List<QuarantinedLocalRecord>> read(
    LocalStorage storage,
    String storageKey,
  ) async {
    final raw = await storage.read(keyFor(storageKey));
    if (raw == null || raw.trim().isEmpty) {
      return <QuarantinedLocalRecord>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return <QuarantinedLocalRecord>[
          QuarantinedLocalRecord(dataset: unreadableDataset, raw: raw),
        ];
      }
      final records = decoded[recordsField];
      if (records is! List) {
        return <QuarantinedLocalRecord>[
          QuarantinedLocalRecord(dataset: unreadableDataset, raw: raw),
        ];
      }
      final result = <QuarantinedLocalRecord>[];
      for (final entry in records) {
        if (entry is Map &&
            entry[datasetField] is String &&
            entry.containsKey(rawField)) {
          result.add(
            QuarantinedLocalRecord(
              dataset: entry[datasetField] as String,
              raw: entry[rawField],
            ),
          );
        } else {
          result.add(
            QuarantinedLocalRecord(dataset: unreadableDataset, raw: entry),
          );
        }
      }
      return result;
    } on Object catch (_) {
      return <QuarantinedLocalRecord>[
        QuarantinedLocalRecord(dataset: unreadableDataset, raw: raw),
      ];
    }
  }

  /// Adds incoming records while keeping existing quarantine entries and
  /// avoiding duplicate copies of the same broken record on repeated reads.
  static List<QuarantinedLocalRecord> merge(
    List<QuarantinedLocalRecord> existing,
    Iterable<QuarantinedLocalRecord> incoming,
  ) {
    final existingCounts = <String, int>{};
    for (final record in existing) {
      existingCounts.update(
        record.fingerprint,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final result = List<QuarantinedLocalRecord>.of(existing);
    final incomingCounts = <String, int>{};
    for (final record in incoming) {
      final fingerprint = record.fingerprint;
      final seen = incomingCounts.update(
        fingerprint,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      if (seen > (existingCounts[fingerprint] ?? 0)) {
        result.add(record);
      }
    }
    return result;
  }

  /// Merges [incoming] into the quarantine key, writing only when needed.
  static Future<void> record(
    LocalStorage storage,
    String storageKey,
    Iterable<QuarantinedLocalRecord> incoming,
  ) async {
    final records = incoming.toList(growable: false);
    if (records.isEmpty) {
      return;
    }
    final existing = await read(storage, storageKey);
    final merged = merge(existing, records);
    if (merged.length == existing.length) {
      return;
    }
    final encoded = jsonEncode(<String, dynamic>{
      versionField: formatVersion,
      recordsField: merged
          .map((record) => record.toJson())
          .toList(growable: false),
    });
    await storage.write(keyFor(storageKey), encoded);
  }
}
