import 'share_payload.dart';

/// Text handed to a share sheet or clipboard for [payload].
///
/// A link is appended when it is not already part of the text, so the shared
/// message stays usable on platforms that only accept plain text.
String composeShareText(SharePayload payload) {
  final url = payload.url?.trim();
  if (url == null || url.isEmpty || payload.text.contains(url)) {
    return payload.text;
  }
  return '${payload.text}\n$url';
}
