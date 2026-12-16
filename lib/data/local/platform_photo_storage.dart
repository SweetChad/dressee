export 'platform_photo_storage_stub.dart'
    if (dart.library.io) 'platform_photo_storage_io.dart'
    if (dart.library.html) 'platform_photo_storage_web.dart';
