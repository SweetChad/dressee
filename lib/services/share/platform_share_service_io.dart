import 'android_share_service.dart';
import 'share_service.dart';

/// Creates a [ShareService] backed by the Android share sheet.
ShareService createPlatformShareService() => AndroidShareService();
