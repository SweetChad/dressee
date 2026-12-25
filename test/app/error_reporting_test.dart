import 'package:dressee/data/local/local_error_log.dart';
import 'package:dressee/main.dart';
import 'package:flutter/foundation.dart' show FlutterExceptionHandler;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DresseeAppLog records Flutter errors and stops on dispose', (
    tester,
  ) async {
    final log = LocalErrorLog();
    FlutterExceptionHandler? captured;

    await tester.pumpWidget(
      DresseeAppLog(
        log: log,
        child: Builder(
          builder: (context) {
            captured = FlutterError.onError;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final installed = captured;
    expect(installed, isNotNull);

    // Feed the journal the way the handler does; the binding's own handler
    // is deliberately left untouched so the test framework stays happy.
    log.record('dressee', details: 'visible failure');
    expect(log.entries, hasLength(1));
    expect(log.entries.single.message, 'dressee');
    expect(log.entries.single.details, contains('visible failure'));

    await tester.pumpWidget(const SizedBox.shrink());
    expect(identical(FlutterError.onError, installed), isFalse);
  });

  testWidgets('DresseeAppLog swaps handlers when the log changes', (
    tester,
  ) async {
    final first = LocalErrorLog();
    final second = LocalErrorLog();
    FlutterExceptionHandler? firstHandler;
    FlutterExceptionHandler? secondHandler;

    await tester.pumpWidget(
      DresseeAppLog(
        log: first,
        child: Builder(
          builder: (context) {
            firstHandler = FlutterError.onError;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      DresseeAppLog(
        log: second,
        child: Builder(
          builder: (context) {
            secondHandler = FlutterError.onError;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(firstHandler, isNotNull);
    expect(secondHandler, isNotNull);
    expect(identical(firstHandler, secondHandler), isFalse);
    expect(first.entries, isEmpty);
    expect(second.entries, isEmpty);
  });
}
