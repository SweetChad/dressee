import 'package:dressee/data/local/local.dart';
import 'package:dressee/services/recognition/recognition_result.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/batch_add_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Recognizer implements RecognitionService {
  @override
  Future<RecognitionResult> recognizeItem(String imagePath) async {
    return RecognitionResult(items: const <RecognizedItem>[], confidence: 0);
  }

  @override
  Future<RecognitionResult> recognizeOutfit(String imagePath) async {
    return recognizeItem(imagePath);
  }
}

void main() {
  testWidgets('batch sheet states that only colors are determined from photos', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: BatchAddSheet(
            recognition: _Recognizer(),
            multiPhotoPicker: () async => const <String>['/photos/one.jpg'],
            photoStorage: const PassthroughPhotoStorage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('batch-add-pick')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('цвета определятся по фото'), findsOneWidget);
    expect(find.text('Выберите категорию'), findsOneWidget);
  });
}
