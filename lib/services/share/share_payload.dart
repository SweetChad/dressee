/// The content handed to a sharing backend.
///
/// [url] is optional so a payload can describe a look that has no public link
/// yet; on the web a link is usually appended so it can be copied.
class SharePayload {
  const SharePayload({required this.title, required this.text, this.url});

  final String title;
  final String text;
  final String? url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharePayload &&
          other.title == title &&
          other.text == text &&
          other.url == url;

  @override
  int get hashCode => Object.hash(title, text, url);

  @override
  String toString() => 'SharePayload(title: $title, url: $url)';
}
