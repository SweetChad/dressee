import 'share_payload.dart';
import 'share_result.dart';

/// Shares an outfit via the platform's native share sheet (Android) or a
/// link / clipboard fallback (web).
///
/// Implementations must never throw on unavailable sharing: they should return
/// a [ShareResult] with [ShareStatus.failed] so the caller can fall back to
/// copying a link or text.
abstract interface class ShareService {
  Future<ShareResult> share(SharePayload payload);
}
