import 'package:dressee/l10n/l10n.dart';

import 'share_payload.dart';
import 'share_result.dart';
import 'share_service.dart';
import 'share_text.dart';

typedef NativeShareCallback = Future<bool> Function(SharePayload payload);
typedef ClipboardWriteCallback = Future<void> Function(String text);

/// Shares through a native callback and falls back to the clipboard.
///
/// Native sharing is considered successful only when [shareNative] completes
/// with `true`. Any error or `false` falls back to copying [composeShareText]
/// into the clipboard. Failures are always reported as [ShareStatus.failed],
/// never thrown, so callers can still show a SnackBar.
class PlatformShareService implements ShareService {
  const PlatformShareService({
    required this.shareNative,
    required this.writeClipboard,
  });

  final NativeShareCallback shareNative;
  final ClipboardWriteCallback writeClipboard;

  @override
  Future<ShareResult> share(SharePayload payload) async {
    _validate(payload);

    try {
      final shared = await shareNative(payload);
      if (shared) {
        return ShareResult(
          status: ShareStatus.shared,
          message: appStrings.shareSent,
        );
      }
    } on Object catch (_) {
      // Fall through to copying the text.
    }

    try {
      await writeClipboard(composeShareText(payload));
      final url = payload.url?.trim();
      final hasUrl = url != null && url.isNotEmpty;
      return ShareResult(
        status: ShareStatus.copied,
        message: hasUrl
            ? appStrings.shareLinkCopied
            : appStrings.shareTextCopied,
      );
    } on Object catch (_) {
      return ShareResult(
        status: ShareStatus.failed,
        message: appStrings.shareFailed,
      );
    }
  }

  void _validate(SharePayload payload) {
    if (payload.title.trim().isEmpty) {
      throw ArgumentError.value(payload.title, 'title', 'must not be blank');
    }
    if (payload.text.trim().isEmpty) {
      throw ArgumentError.value(payload.text, 'text', 'must not be blank');
    }
  }
}
