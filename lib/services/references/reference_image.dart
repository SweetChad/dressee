/// A single licensed stock photo used as a style reference.
///
/// Instances always point at an absolute HTTP(S) image, so callers never have
/// to guard against broken elements.
class ReferenceImage {
  ReferenceImage({
    required this.id,
    required this.url,
    this.thumbnailUrl,
    this.photographer,
    required this.source,
    this.license,
    this.pageUrl,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (url.trim().isEmpty) {
      throw ArgumentError.value(url, 'url', 'must not be empty');
    }
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      throw ArgumentError.value(
        url,
        'url',
        'must start with http:// or https://',
      );
    }
    if (source.trim().isEmpty) {
      throw ArgumentError.value(source, 'source', 'must not be empty');
    }
  }

  final String id;
  final String url;
  final String? thumbnailUrl;
  final String? photographer;
  final String source;
  final String? license;
  final String? pageUrl;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceImage &&
          other.id == id &&
          other.url == url &&
          other.thumbnailUrl == thumbnailUrl &&
          other.photographer == photographer &&
          other.source == source &&
          other.license == license &&
          other.pageUrl == pageUrl;

  @override
  int get hashCode => Object.hash(
    id,
    url,
    thumbnailUrl,
    photographer,
    source,
    license,
    pageUrl,
  );

  @override
  String toString() =>
      'ReferenceImage(id: $id, url: $url, source: $source, '
      'photographer: $photographer)';
}
