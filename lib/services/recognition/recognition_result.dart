import 'package:dressee/domain/models/json_utils.dart';
import 'package:dressee/domain/models/models.dart';

final RegExp _hexColorPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// A single item proposed by the recognition service.
///
/// Values are suggestions: the user is free to edit any of them afterwards.
class RecognizedItem {
  RecognizedItem({
    required this.category,
    required List<String> colors,
    required this.pattern,
    required this.confidence,
    this.suggestedName,
  }) : colors = List<String>.unmodifiable(colors) {
    _validate();
  }

  final ItemCategory category;
  final List<String> colors;
  final Pattern pattern;
  final double confidence;
  final String? suggestedName;

  void _validate() {
    if (confidence.isNaN || confidence < 0 || confidence > 1) {
      throw ArgumentError.value(
        confidence,
        'confidence',
        'must be within [0, 1]',
      );
    }
    if (colors.isEmpty) {
      throw ArgumentError('colors must contain at least one color');
    }
    for (final color in colors) {
      if (!_hexColorPattern.hasMatch(color)) {
        throw ArgumentError.value(
          color,
          'colors',
          'must use the hex format #RRGGBB',
        );
      }
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecognizedItem &&
          other.category == category &&
          listEquals(other.colors, colors) &&
          other.pattern == pattern &&
          other.confidence == confidence &&
          other.suggestedName == suggestedName;

  @override
  int get hashCode => Object.hash(
    category,
    listHash(colors),
    pattern,
    confidence,
    suggestedName,
  );

  @override
  String toString() =>
      'RecognizedItem(category: ${category.name}, colors: $colors, '
      'pattern: ${pattern.name}, confidence: $confidence, '
      'suggestedName: $suggestedName)';
}

/// The outcome of a recognition request: one or more proposed items.
class RecognitionResult {
  RecognitionResult({
    required List<RecognizedItem> items,
    required this.confidence,
  }) : items = List<RecognizedItem>.unmodifiable(items) {
    _validate();
  }

  final List<RecognizedItem> items;
  final double confidence;

  /// The most prominent proposal, or `null` when there are no items.
  RecognizedItem? get primary => items.isEmpty ? null : items.first;

  void _validate() {
    if (items.isEmpty) {
      throw ArgumentError('items must contain at least one recognized item');
    }
    if (confidence.isNaN || confidence < 0 || confidence > 1) {
      throw ArgumentError.value(
        confidence,
        'confidence',
        'must be within [0, 1]',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecognitionResult &&
          listEquals(other.items, items) &&
          other.confidence == confidence;

  @override
  int get hashCode => Object.hash(listHash(items), confidence);

  @override
  String toString() =>
      'RecognitionResult(items: $items, confidence: $confidence)';
}
