import 'package:image_picker/image_picker.dart';

/// Picks a photo and returns its local path, or `null` when cancelled.
typedef PhotoPicker = Future<String?> Function();

/// Picks several photos and returns their local paths.
///
/// Returns an empty list when the user cancels. The picker is behind a
/// typedef so widget tests can inject a fake without touching platform
/// channels.
typedef MultiPhotoPicker = Future<List<String>> Function();

/// Opens the system gallery picker and returns the chosen image path.
///
/// Returns `null` when the user cancels. The picker is behind a typedef so
/// widget tests can inject a fake without touching platform channels.
Future<String?> pickPhotoFromGallery() => _pick(ImageSource.gallery);

/// Opens the system camera and returns the captured image path.
Future<String?> pickPhotoFromCamera() => _pick(ImageSource.camera);

/// Opens the system gallery picker in multi-select mode.
Future<List<String>> pickMultiplePhotosFromGallery() async {
  final picker = ImagePicker();
  final files = await picker.pickMultiImage(imageQuality: 85);
  return files.map((file) => file.path).toList(growable: false);
}

Future<String?> _pick(ImageSource source) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(source: source, imageQuality: 85);
  return file?.path;
}
