import 'fallback_share_service.dart';
import 'share_service.dart';

/// Fallback used on platforms without a native share implementation.
ShareService createPlatformShareService() => PlatformShareService(
  shareNative: (_) async => false,
  writeClipboard: (_) async => throw UnsupportedError('clipboard unavailable'),
);
