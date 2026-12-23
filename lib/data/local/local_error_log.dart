/// One recorded local failure.
class LocalErrorLogEntry {
  const LocalErrorLogEntry({
    required this.message,
    required this.timestamp,
    this.details,
  });

  final String message;
  final DateTime timestamp;
  final String? details;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'message': message,
    'timestamp': timestamp.toIso8601String(),
    if (details != null) 'details': details,
  };
}

/// Bounded in-memory journal for local failures shown to the user.
class LocalErrorLog {
  LocalErrorLog({this.maxEntries = 50}) : assert(maxEntries > 0);

  final int maxEntries;
  final List<LocalErrorLogEntry> _entries = <LocalErrorLogEntry>[];

  List<LocalErrorLogEntry> get entries =>
      List<LocalErrorLogEntry>.unmodifiable(_entries);

  void record(String message, {String? details, DateTime? at}) {
    _entries.add(
      LocalErrorLogEntry(
        message: message,
        timestamp: at ?? DateTime.now(),
        details: details,
      ),
    );
    while (_entries.length > maxEntries) {
      _entries.removeAt(0);
    }
  }

  void clear() {
    _entries.clear();
  }
}
