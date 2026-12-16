import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Displays a photo from a browser URL, including `blob:` and `data:` URLs.
class PhotoPreview extends StatelessWidget {
  const PhotoPreview({
    super.key,
    required this.path,
    this.width,
    this.height,
  });

  final String path;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('data:')) {
      final comma = path.indexOf(',');
      if (comma > 0) {
        try {
          final bytes = base64Decode(path.substring(comma + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _Placeholder(width: width, height: height),
          );
        } catch (_) {
          // Fall through to the network image below.
        }
      }
    }
    return Image.network(
      path,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _Placeholder(width: width, height: height),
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
