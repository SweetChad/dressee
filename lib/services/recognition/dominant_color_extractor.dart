import 'dart:typed_data';

import 'package:dressee/domain/utils/color_lab.dart';

/// Dominant colors found in an image and the share of the main one.
class ColorAnalysis {
  ColorAnalysis({required List<String> colors, required this.dominantShare})
    : colors = List<String>.unmodifiable(colors);

  /// Hex colors (`#RRGGBB`) ordered from most to least frequent.
  final List<String> colors;

  /// Fraction of analyzed pixels covered by the most frequent color cluster.
  ///
  /// When a dominant uniform background is detected, it is excluded from the
  /// analysis, so this is the share among foreground pixels.
  final double dominantShare;
}

/// Extracts a small palette of dominant colors from RGBA pixel data.
///
/// Before clustering, a uniform background connected to the image border is
/// detected and excluded. If the border is not dominated by one color, or the
/// foreground is too small (or covers the whole frame), all opaque pixels are
/// used as before. This keeps the palette useful for photos of clothes on a
/// plain background without needing a segmentation model.
class DominantColorExtractor {
  const DominantColorExtractor({
    this.maxColors = 3,
    this.minShare = 0.05,
    this.mergeDistance = 48,
    this.useLab = false,
    this.labMergeDistance = 18,
    this.removeBackground = true,
    this.backgroundTolerance = 48,
    this.backgroundMinShare = 0.65,
    this.minForegroundShare = 0.10,
  }) : assert(maxColors > 0),
       assert(minShare >= 0 && minShare <= 1),
       assert(mergeDistance >= 0),
       assert(labMergeDistance >= 0),
       assert(backgroundTolerance >= 0),
       assert(backgroundMinShare > 0 && backgroundMinShare <= 1),
       assert(minForegroundShare >= 0 && minForegroundShare <= 1);

  final int maxColors;
  final double minShare;
  final double mergeDistance;

  /// Whether to merge clusters by CIE76 Delta E in Lab instead of RGB distance.
  final bool useLab;

  /// Maximum Lab Delta E treated as the same color when [useLab] is enabled.
  final double labMergeDistance;

  /// Whether to detect and exclude a uniform border-connected background.
  final bool removeBackground;

  /// Maximum RGB distance from the background color still treated as background.
  final double backgroundTolerance;

  /// Minimum share of border pixels matching the candidate background.
  final double backgroundMinShare;

  /// Minimum share of opaque pixels that must remain after background removal.
  final double minForegroundShare;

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

    var opaquePixels = 0;
    for (var offset = 0; offset < pixelCount * 4; offset += 4) {
      if (rgba[offset + 3] >= 128) {
        opaquePixels += 1;
      }
    }
    if (opaquePixels == 0) {
      throw const FormatException('Image has no visible pixels');
    }

    Uint8List? backgroundMask;
    if (removeBackground) {
      backgroundMask = _detectBackgroundMask(
        rgba,
        width: width,
        height: height,
        pixelCount: pixelCount,
        opaquePixels: opaquePixels,
      );
    }

    final buckets = <int, _Bucket>{};
    var analyzedPixels = 0;
    for (var pixel = 0; pixel < pixelCount; pixel++) {
      final offset = pixel * 4;
      final alpha = rgba[offset + 3];
      if (alpha < 128) {
        continue;
      }
      if (backgroundMask != null && backgroundMask[pixel] == 1) {
        continue;
      }
      final red = rgba[offset];
      final green = rgba[offset + 1];
      final blue = rgba[offset + 2];
      analyzedPixels += 1;
      final key = ((red >> 3) << 10) | ((green >> 3) << 5) | (blue >> 3);
      final bucket = buckets.putIfAbsent(key, () => _Bucket(key));
      bucket
        ..count += 1
        ..sumRed += red
        ..sumGreen += green
        ..sumBlue += blue;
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
      final bucketLab = useLab
          ? LabColor.fromRgb(red.round(), green.round(), blue.round())
          : null;
      _Cluster? closest;
      for (final cluster in clusters) {
        final isClose = useLab
            ? bucketLab!.distanceTo(
                    LabColor.fromRgb(
                      cluster.red.round(),
                      cluster.green.round(),
                      cluster.blue.round(),
                    ),
                  ) <=
                  labMergeDistance
            : cluster.distanceSquaredTo(red, green, blue) <= maxSquaredDistance;
        if (isClose) {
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
      final share = cluster.count / analyzedPixels;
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
      dominantShare: clusters.first.count / analyzedPixels,
    );
  }

  /// Returns a mask of opaque background pixels, or `null` when no reliable
  /// uniform background could be separated.
  Uint8List? _detectBackgroundMask(
    Uint8List rgba, {
    required int width,
    required int height,
    required int pixelCount,
    required int opaquePixels,
  }) {
    final borderSeen = Uint8List(pixelCount);
    final border = <int>[];
    void addBorderPixel(int x, int y) {
      final index = y * width + x;
      if (borderSeen[index] == 1) {
        return;
      }
      borderSeen[index] = 1;
      if (rgba[index * 4 + 3] >= 128) {
        border.add(index);
      }
    }

    for (var x = 0; x < width; x++) {
      addBorderPixel(x, 0);
      addBorderPixel(x, height - 1);
    }
    for (var y = 0; y < height; y++) {
      addBorderPixel(0, y);
      addBorderPixel(width - 1, y);
    }
    if (border.isEmpty) {
      return null;
    }

    // Pick the densest quantized border color, then merge nearby border
    // pixels so slight lighting variation in the background still counts.
    final buckets = <int, _BorderBucket>{};
    for (final index in border) {
      final offset = index * 4;
      final red = rgba[offset];
      final green = rgba[offset + 1];
      final blue = rgba[offset + 2];
      final key = ((red >> 3) << 10) | ((green >> 3) << 5) | (blue >> 3);
      final bucket = buckets.putIfAbsent(key, () => _BorderBucket(key));
      bucket
        ..count += 1
        ..sumRed += red
        ..sumGreen += green
        ..sumBlue += blue;
    }
    final sortedBorderBuckets = buckets.values.toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    final densest = sortedBorderBuckets.first;
    final seedRed = densest.sumRed / densest.count;
    final seedGreen = densest.sumGreen / densest.count;
    final seedBlue = densest.sumBlue / densest.count;

    final toleranceSquared = backgroundTolerance * backgroundTolerance;
    var matched = 0;
    var matchedRed = 0.0;
    var matchedGreen = 0.0;
    var matchedBlue = 0.0;
    for (final index in border) {
      final offset = index * 4;
      final red = rgba[offset];
      final green = rgba[offset + 1];
      final blue = rgba[offset + 2];
      final dr = red - seedRed;
      final dg = green - seedGreen;
      final db = blue - seedBlue;
      if (dr * dr + dg * dg + db * db <= toleranceSquared) {
        matched += 1;
        matchedRed += red;
        matchedGreen += green;
        matchedBlue += blue;
      }
    }
    if (matched / border.length < backgroundMinShare) {
      return null;
    }

    final backgroundRed = matchedRed / matched;
    final backgroundGreen = matchedGreen / matched;
    final backgroundBlue = matchedBlue / matched;

    final mask = Uint8List(pixelCount);
    final queue = <int>[];
    for (final index in border) {
      if (_withinDistance(
        rgba,
        index,
        backgroundRed,
        backgroundGreen,
        backgroundBlue,
        toleranceSquared,
      )) {
        mask[index] = 1;
        queue.add(index);
      }
    }

    var head = 0;
    while (head < queue.length) {
      final index = queue[head++];
      final x = index % width;
      final y = index ~/ width;
      if (x > 0) {
        _visitBackgroundNeighbor(
          rgba,
          index - 1,
          mask,
          queue,
          backgroundRed,
          backgroundGreen,
          backgroundBlue,
          toleranceSquared,
        );
      }
      if (x + 1 < width) {
        _visitBackgroundNeighbor(
          rgba,
          index + 1,
          mask,
          queue,
          backgroundRed,
          backgroundGreen,
          backgroundBlue,
          toleranceSquared,
        );
      }
      if (y > 0) {
        _visitBackgroundNeighbor(
          rgba,
          index - width,
          mask,
          queue,
          backgroundRed,
          backgroundGreen,
          backgroundBlue,
          toleranceSquared,
        );
      }
      if (y + 1 < height) {
        _visitBackgroundNeighbor(
          rgba,
          index + width,
          mask,
          queue,
          backgroundRed,
          backgroundGreen,
          backgroundBlue,
          toleranceSquared,
        );
      }
    }

    final backgroundPixels = queue.length;
    if (backgroundPixels == 0) {
      return null;
    }
    final foregroundPixels = opaquePixels - backgroundPixels;
    final minForeground = (opaquePixels * minForegroundShare).ceil();
    if (foregroundPixels < minForeground || foregroundPixels <= 0) {
      return null;
    }
    return mask;
  }

  bool _withinDistance(
    Uint8List rgba,
    int index,
    double red,
    double green,
    double blue,
    double toleranceSquared,
  ) {
    final offset = index * 4;
    if (rgba[offset + 3] < 128) {
      return false;
    }
    final dr = rgba[offset] - red;
    final dg = rgba[offset + 1] - green;
    final db = rgba[offset + 2] - blue;
    return dr * dr + dg * dg + db * db <= toleranceSquared;
  }

  void _visitBackgroundNeighbor(
    Uint8List rgba,
    int index,
    Uint8List mask,
    List<int> queue,
    double red,
    double green,
    double blue,
    double toleranceSquared,
  ) {
    if (mask[index] == 1) {
      return;
    }
    if (!_withinDistance(rgba, index, red, green, blue, toleranceSquared)) {
      return;
    }
    mask[index] = 1;
    queue.add(index);
  }
}

class _BorderBucket {
  _BorderBucket(this.key);

  final int key;
  int count = 0;
  int sumRed = 0;
  int sumGreen = 0;
  int sumBlue = 0;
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
