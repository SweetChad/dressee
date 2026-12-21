import 'package:dressee/data/data.dart';
import 'package:dressee/services/recognition/stub_recognition_service.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(InMemoryWardrobeRepository repository, String path) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: WardrobeScreen(
      repository: repository,
      recognition: StubRecognitionService(),
      photoPicker: () async => path,
    ),
  );
}

void main() {
  testWidgets(
    'a generic single-item photo is saved once by the photo outfit action',
    (tester) async {
      final repository = InMemoryWardrobeRepository();
      await tester.pumpWidget(
        _wrap(repository, '/cache/image_picker_12345.jpg'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('wardrobe-add-outfit-photo')));
      await tester.pumpAndSettle();

      final saved = await repository.getAll();
      expect(saved, hasLength(1));
      expect(saved.single.photoPath, '/cache/image_picker_12345.jpg');
      expect(find.text('Добавлена 1 вещь'), findsOneWidget);
    },
  );

  testWidgets(
    'an explicitly named look still adds both recognized outfit pieces',
    (tester) async {
      final repository = InMemoryWardrobeRepository();
      await tester.pumpWidget(_wrap(repository, '/photos/look.jpg'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('wardrobe-add-outfit-photo')));
      await tester.pumpAndSettle();

      final saved = await repository.getAll();
      expect(saved, hasLength(2));
      expect(find.text('Добавлено 2 вещей'), findsOneWidget);
    },
  );
}
