import 'dart:typed_data';

/// Dominant colors found in an image and the share of the main one.
class ColorAnalysis {
  ColorAnalysis({required List<String> colors, required this.dominantShare})
    : colors = List<String>.unmodifiable(colors);

  /// Hex colors (`#RRGGBB`) ordered from most to least frequent.
  final List<String> colors;

  /// Fraction of opaque pixels covered by the most frequent color cluster.
  final double dominantShare;
}

/// Extracts a small palette of dominant colors from RGBA pixel data.
class DominantColorExtractor {
  const DominantColorExtractor({
    this.maxColors = 3,
    this.minShare = 0.05,
    this.mergeDistance = 48,
  }) : assert(maxColors > 0),
       assert(minShare >= 0 && minShare <= 1),
       assert(mergeDistance >= 0);

  final int maxColors;
  final double minShare;
  final double mergeDistance;

  /// Analyzes [rgba] pixels (4 bytes per pixel) of a `width` × `height` image.
  ColorAnalysis extract(
    Uint8List rgba, {
    required int width,
    required int height,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('width and height must be positive');
    }
    final pixelCount = width * height;
    if (rgba.length < pixelCount * 4) {
      throw ArgumentError('rgba buffer is shorter than width * height * 4');
    }

    final buckets = <int, _Bucket>{};
    var opaquePixels = 0;
    for (var offset = 0; offset < pixelCount * 4; offset += 4) {
      final alpha = rgba[offset + 3];
      if (alpha < 128) {
        continue;
      }
      final red = rgba[offset];
      final green = rgba[offset + 1];
      final blue = rgba[offset + 2];
      opaquePixels += 1;
      final key = ((red >> 3) << 10) | ((green >> 3) << 5) | (blue >> 3);
      final bucket = buckets.putIfAbsent(key, () => _Bucket(key));
      bucket
        ..count += 1
        ..sumRed += red
        ..sumGreen += green
        ..sumBlue += blue;
    }
    if (opaquePixels == 0) {
      throw const FormatException('Image has no visible pixels');
    }

    final sortedBuckets = buckets.values.toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });

    final maxSquaredDistance = mergeDistance * mergeDistance;
    final clusters = <_Cluster>[];
    for (final bucket in sortedBuckets) {
      final red = bucket.sumRed / bucket.count;
      final green = bucket.sumGreen / bucket.count;
      final blue = bucket.sumBlue / bucket.count;
      _Cluster? closest;
      for (final cluster in clusters) {
        if (cluster.distanceSquaredTo(red, green, blue) <= maxSquaredDistance) {
          closest = cluster;
          break;
        }
      }
      if (closest == null) {
        clusters.add(
          _Cluster(
            order: clusters.length,
            count: bucket.count,
            sumRed: bucket.sumRed.toDouble(),
            sumGreen: bucket.sumGreen.toDouble(),
            sumBlue: bucket.sumBlue.toDouble(),
          ),
        );
      } else {
        closest
          ..count += bucket.count
          ..sumRed += bucket.sumRed
          ..sumGreen += bucket.sumGreen
          ..sumBlue += bucket.sumBlue;
      }
    }

    clusters.sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : a.order.compareTo(b.order);
    });

    final selected = <_Cluster>[];
    for (final cluster in clusters) {
      final share = cluster.count / opaquePixels;
      if (selected.isNotEmpty && share < minShare) {
        continue;
      }
      selected.add(cluster);
      if (selected.length >= maxColors) {
        break;
      }
    }

    return ColorAnalysis(
      colors: selected.map((cluster) => cluster.toHex()).toList(),
      dominantShare: clusters.first.count / opaquePixels,
    );
  }
}

class _Bucket {
  _Bucket(this.key);

  final int key;
  int count = 0;
  int sumRed = 0;
  int sumGreen = 0;
  int sumBlue = 0;
}

class _Cluster {
  _Cluster({
    required this.order,
    required this.count,
    required this.sumRed,
    required this.sumGreen,
    required this.sumBlue,
  });

  final int order;
  int count;
  double sumRed;
  double sumGreen;
  double sumBlue;

  double get red => sumRed / count;
  double get green => sumGreen / count;
  double get blue => sumBlue / count;

  double distanceSquaredTo(
    double otherRed,
    double otherGreen,
    double otherBlue,
  ) {
    final redDelta = red - otherRed;
    final greenDelta = green - otherGreen;
    final blueDelta = blue - otherBlue;
    return redDelta * redDelta +
        greenDelta * greenDelta +
        blueDelta * blueDelta;
  }

  String toHex() {
    return '#${_channelHex(red)}${_channelHex(green)}${_channelHex(blue)}';
  }

  String _channelHex(double value) {
    final channel = value.round().clamp(0, 255);
    return channel.toRadixString(16).padLeft(2, '0').toUpperCase();
  }
}
