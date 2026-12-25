import 'dart:io';

import 'package:dressee/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('error states do not tell the user to check an internet connection', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (file) => file.path.endsWith('.dart') || file.path.endsWith('.arb'),
        )
        .toList(growable: false);

    expect(files, isNotEmpty);
    for (final file in files) {
      final source = file.readAsStringSync();
      expect(
        source.contains('Проверьте подключение'),
        isFalse,
        reason: '${file.path} still mentions a network connection',
      );
    }

    expect(appStrings.tryAgain, 'Попробуйте ещё раз.');
    for (final path in <String>[
      'lib/ui/looks/looks_screen.dart',
      'lib/ui/profile/profile_screen.dart',
      'lib/ui/wardrobe/wardrobe_screen.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('context.l10n.tryAgain'),
        reason: '$path should keep a friendly retry hint',
      );
    }
  });
}
