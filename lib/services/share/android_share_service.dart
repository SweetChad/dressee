import 'package:flutter/services.dart';

import 'clipboard_writer.dart';
import 'fallback_share_service.dart';
import 'share_payload.dart';
import 'share_result.dart';
import 'share_service.dart';
import 'share_text.dart';

/// Shares through the Android `dressee/share` method channel.
///
/// The channel opens the system share chooser. When it is missing, reports
/// failure, or throws, the service falls back to copying the text.
class AndroidShareService implements ShareService {
  AndroidShareService({
    MethodChannel? channel,
    ClipboardWriteCallback? writeClipboard,
  }) : _channel = channel ?? const MethodChannel('dressee/share'),
       _writeClipboard = writeClipboard ?? writeShareTextToClipboard;

  final MethodChannel _channel;
  final ClipboardWriteCallback _writeClipboard;

  @override
  Future<ShareResult> share(SharePayload payload) {
    final delegate = PlatformShareService(
      shareNative: (payload) async {
        final shared = await _channel.invokeMethod<bool>(
          'share',
          <String, Object?>{
            'title': payload.title,
            'text': composeShareText(payload),
            'url': payload.url ?? '',
          },
        );
        return shared ?? false;
      },
      writeClipboard: _writeClipboard,
    );
    return delegate.share(payload);
  }
}
