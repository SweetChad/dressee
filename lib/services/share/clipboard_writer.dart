import 'package:flutter/services.dart';

/// Copies [text] to the system clipboard using Flutter's cross-platform API.
Future<void> writeShareTextToClipboard(String text) async {
  await Clipboard.setData(ClipboardData(text: text));
}
