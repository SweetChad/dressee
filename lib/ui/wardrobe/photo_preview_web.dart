import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Displays a photo from a browser URL, including `blob:` and `data:` URLs.
class PhotoPreview extends StatelessWidget {
  const PhotoPreview({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.semanticLabel,
  });

  final String path;
  final double? width;
  final double? height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final width = this.width;
    final height = this.height;
    final devicePixelRatio =
        MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
    final cacheWidth = width == null
        ? null
        : (width * devicePixelRatio).round();
    final cacheHeight = height == null
        ? null
        : (height * devicePixelRatio).round();
    final preview = LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth =
            width ??
            (constraints.hasBoundedWidth ? constraints.maxWidth : null);
        final effectiveHeight =
            height ??
            (constraints.hasBoundedHeight ? constraints.maxHeight : null);
        final resolvedCacheWidth =
            cacheWidth ??
            (effectiveWidth == null
                ? null
                : (effectiveWidth * devicePixelRatio).round());
        final resolvedCacheHeight =
            cacheHeight ??
            (effectiveHeight == null
                ? null
                : (effectiveHeight * devicePixelRatio).round());
        if (path.startsWith('data:')) {
          final comma = path.indexOf(',');
          if (comma > 0) {
            try {
              final bytes = base64Decode(path.substring(comma + 1));
              return Image.memory(
                bytes,
                width: width,
                height: height,
                cacheWidth: resolvedCacheWidth,
                cacheHeight: resolvedCacheHeight,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    _Placeholder(width: width, height: height),
              );
            } on Object catch (_) {
              // Fall through to the network image below.
            }
          }
        }
        return Image.network(
          path,
          width: width,
          height: height,
          cacheWidth: resolvedCacheWidth,
          cacheHeight: resolvedCacheHeight,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _Placeholder(width: width, height: height),
        );
      },
    );
    final label = semanticLabel;
    if (label == null || label.isEmpty) {
      return preview;
    }
    return Semantics(
      container: true,
      image: true,
      label: label,
      child: ExcludeSemantics(child: preview),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFE8E2DA),
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined),
    );
  }
}
