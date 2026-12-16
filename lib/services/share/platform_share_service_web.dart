import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'clipboard_writer.dart';
import 'fallback_share_service.dart';
import 'share_payload.dart';
import 'share_service.dart';
import 'share_text.dart';

@JS('navigator')
external JSObject get _navigator;

/// Creates a [ShareService] that tries the browser Web Share API and falls
/// back to copying the text to the clipboard.
ShareService createPlatformShareService() => PlatformShareService(
  shareNative: _navigatorShare,
  writeClipboard: writeShareTextToClipboard,
);

Future<bool> _navigatorShare(SharePayload payload) async {
  if (!_navigator.has('share')) {
    return false;
  }
  final share = _navigator['share'];
  if (share == null) {
    return false;
  }
  final data = <String, Object?>{
    'title': payload.title,
    'text': composeShareText(payload),
  }.jsify();
  final result = (share as JSFunction).callAsFunction(_navigator, data);
  if (result != null) {
    await (result as JSPromise<JSAny?>).toDart;
  }
  return true;
}
