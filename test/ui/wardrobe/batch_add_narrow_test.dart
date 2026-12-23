import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/batch_add_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FixedRecognition implements RecognitionService {
  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    return RecognitionResult(
      items: <RecognizedItem>[
        RecognizedItem(
          category: ItemCategory.top,
          colors: const <String>['#2B4C7E'],
          pattern: Pattern.solid,
          confidence: 0.8,
          suggestedName: 'Футболка',
        ),
      ],
      confidence: 0.8,
    );
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    return recognizeItem(imagePath);
  }
}

void main() {
  testWidgets('batch sheet fits a 320 px screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          );
        },
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                key: const Key('open-batch'),
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => BatchAddSheet(
                      recognition: _FixedRecognition(),
                      multiPhotoPicker: () async => <String>[
                        '/photos/one.jpg',
                        '/photos/two.jpg',
                      ],
                      photoStorage: const PassthroughPhotoStorage(),
                    ),
                  );
                },
                child: const Text('Открыть'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open-batch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-add-pick')));
    await tester.pumpAndSettle();

    final scrollable = find
        .descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    final details = find.byKey(const Key('batch-details-0'));
    await tester.scrollUntilVisible(details, 100, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(details);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('batch-color-0')), findsOneWidget);
    expect(find.byKey(const Key('batch-add-save')), findsOneWidget);
  });
}
