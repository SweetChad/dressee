import 'reference_api.dart';

/// A deterministic [ReferenceApi] used in tests and offline demos.
///
/// Responses are keyed by the exact query string. When [error] is set every
/// call throws it, which lets tests exercise the provider's fallback path.
class StubReferenceApi implements ReferenceApi {
  StubReferenceApi({
    Map<String, List<Map<String, dynamic>>>? responses,
    this.error,
    this.delay = Duration.zero,
  }) : _responses = Map<String, List<Map<String, dynamic>>>.unmodifiable(
         responses ?? const <String, List<Map<String, dynamic>>>{},
       );

  final Map<String, List<Map<String, dynamic>>> _responses;
  final Object? error;
  final Duration delay;

  /// Queries received so far, in call order.
  final List<String> queries = <String>[];

  @override
  Future<List<Map<String, dynamic>>> search(String query) async {
    queries.add(query);
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return _responses[query] ?? const <Map<String, dynamic>>[];
  }
}
