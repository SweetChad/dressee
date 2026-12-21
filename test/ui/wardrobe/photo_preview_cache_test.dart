import 'dart:convert';
import 'dart:io';

import 'package:dressee/ui/wardrobe/photo_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late Directory directory;
  late File imageFile;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('dressee_preview_cache_');
    imageFile = File('${directory.path}${Platform.pathSeparator}thumb.png')
      ..writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
          '+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  testWidgets('decodes list thumbnails at their displayed pixel size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(devicePixelRatio: 3),
          child: Center(
            child: SizedBox(
              width: 72,
              height: 72,
              child: PhotoPreview(path: imageFile.path),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image as ResizeImage;
    expect(provider.width, 216);
    expect(provider.height, 216);
  });
}
