import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Displays a photo stored on the local file system.
class PhotoPreview extends StatelessWidget {
  const PhotoPreview({super.key, required this.path, this.width, this.height});

  final String path;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final width = this.width;
    final height = this.height;
    final devicePixelRatio =
        MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth =
            width ??
            (constraints.hasBoundedWidth ? constraints.maxWidth : null);
        final effectiveHeight =
            height ??
            (constraints.hasBoundedHeight ? constraints.maxHeight : null);
        final cacheWidth = effectiveWidth == null
            ? null
            : (effectiveWidth * devicePixelRatio).round();
        final cacheHeight = effectiveHeight == null
            ? null
            : (effectiveHeight * devicePixelRatio).round();
        return Image.file(
          File(path),
          width: width,
          height: height,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _Placeholder(width: width, height: height),
        );
      },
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
