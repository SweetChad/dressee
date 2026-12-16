import 'photo_storage.dart';

/// Creates a [PhotoStorage] for the current platform.
Future<PhotoStorage> createPlatformPhotoStorage() async =>
    const PassthroughPhotoStorage();
