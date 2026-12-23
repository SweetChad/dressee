/// Hex color helpers shared by models, recognition and UI forms.
final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

bool isValidHexColor(String value) => _hexColorPattern.hasMatch(value);

/// Parses comma-separated `#RRGGBB` colors, returning null when any is invalid.
List<String>? parseHexColors(String raw) {
  final parts = raw
      .split(',')
      .map((color) => color.trim())
      .where((color) => color.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty || !parts.every(isValidHexColor)) {
    return null;
  }
  return parts;
}

/// Returns the 24-bit RGB value of [hex], or null when it is not `#RRGGBB`.
int? parseHexRgb(String hex) {
  if (!isValidHexColor(hex)) {
    return null;
  }
  return int.parse(hex.substring(1), radix: 16);
}
