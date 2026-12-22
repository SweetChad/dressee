import 'package:dressee/domain/utils/id_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generates prefixed unique UUID v4 identifiers', () {
    final seen = <String>{};
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    for (var i = 0; i < 500; i++) {
      final id = newEntityId('item');
      expect(id, startsWith('item-'));
      expect(pattern.hasMatch(id.substring('item-'.length)), isTrue);
      expect(seen.add(id), isTrue);
    }
  });
}
