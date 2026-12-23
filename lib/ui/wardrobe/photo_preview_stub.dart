import 'package:material_ui/material_ui.dart';

/// Placeholder preview used on platforms without a file or browser image API.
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
    final preview = Container(
      width: width,
      height: height,
      color: const Color(0xFFE8E2DA),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined),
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
