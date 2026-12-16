import 'package:image_picker/image_picker.dart';

/// Picks a photo and returns its local path, or `null` when cancelled.
typedef PhotoPicker = Future<String?> Function();

/// Opens the system gallery picker and returns the chosen image path.
///
/// Returns `null` when the user cancels. The picker is behind a typedef so
/// widget tests can inject a fake without touching platform channels.
Future<String?> pickPhotoFromGallery() => _pick(ImageSource.gallery);

/// Opens the system camera and returns the captured image path.
Future<String?> pickPhotoFromCamera() => _pick(ImageSource.camera);

Future<String?> _pick(ImageSource source) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(source: source, imageQuality: 85);
  return file?.path;
}
