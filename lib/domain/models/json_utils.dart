/// Parses an enum value by its [Enum.name].
///
/// Throws an [ArgumentError] when [raw] is not a known name.
T enumFromName<T extends Enum>(List<T> values, Object? raw, String field) {
  if (raw is String) {
    for (final value in values) {
      if (value.name == raw) {
        return value;
      }
    }
  }
  throw ArgumentError('Invalid "$field" value: $raw');
}

/// Requires a JSON value to be a [String].
String requireString(Object? value, String field) {
  if (value is String) {
    return value;
  }
  throw ArgumentError('Invalid "$field": expected a string');
}

/// Reads an optional JSON [String].
String? optionalString(Object? value, String field) {
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value;
  }
  throw ArgumentError('Invalid "$field": expected a string or null');
}

/// Requires a JSON value to be a [bool].
bool requireBool(Object? value, String field) {
  if (value is bool) {
    return value;
  }
  throw ArgumentError('Invalid "$field": expected a boolean');
}

/// Requires a JSON value to be a list of strings.
List<String> requireStringList(Object? value, String field) {
  if (value is List) {
    final result = <String>[];
    for (final element in value) {
      if (element is! String) {
        throw ArgumentError('Invalid "$field": expected a list of strings');
      }
      result.add(element);
    }
    return result;
  }
  throw ArgumentError('Invalid "$field": expected a list of strings');
}

/// Parses a required ISO-8601 date string.
DateTime requireDateTime(Object? value, String field) {
  final raw = requireString(value, field);
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    throw ArgumentError('Invalid "$field": expected an ISO-8601 date string');
  }
  return parsed;
}

/// Compares two lists element by element.
bool listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) {
      return false;
    }
  }
  return true;
}

/// Compares two sets ignoring iteration order.
bool setEquals<T>(Set<T> a, Set<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  return a.containsAll(b);
}

/// Order-sensitive hash for a list.
int listHash<T>(List<T> values) => Object.hashAll(values);

/// Order-insensitive hash for a set.
int setHash<T>(Set<T> values) => Object.hashAllUnordered(values);
