import 'dart:async';

import 'local_storage.dart';

final Expando<Map<String, Future<void>>> _queues =
    Expando<Map<String, Future<void>>>('local-storage-write-queues');

/// Runs [action] exclusively for the given [storage] and [key].
///
/// Local repositories use a read-modify-write snapshot. Without a queue, two
/// overlapping mutations can both read the same state and the last write wins,
/// silently dropping the other change. The queue is shared by every repository
/// instance using the same [storage] object.
Future<T> runLocalWrite<T>(
  LocalStorage storage,
  String key,
  Future<T> Function() action,
) {
  final queues = _queues[storage] ??= <String, Future<void>>{};
  final previous = queues[key] ?? Future<void>.value();
  final completer = Completer<T>();

  late final Future<void> current;
  current = previous
      .catchError((Object _) {})
      .then((_) async {
        try {
          completer.complete(await action());
        } on Object catch (error, stackTrace) {
          completer.completeError(error, stackTrace);
        }
      })
      .whenComplete(() {
        if (identical(queues[key], current)) {
          queues.remove(key);
        }
      });

  queues[key] = current;
  return completer.future;
}
