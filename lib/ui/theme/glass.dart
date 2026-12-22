import 'dart:ui' as ui;

import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// Soft, colorful ambient layer that gives glass surfaces something to blur.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFFF2F5FA),
              Color(0xFFF7F3EE),
              Color(0xFFEDF3F2),
            ],
            stops: <double>[0, 0.52, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const IgnorePointer(child: CustomPaint(painter: _AmbientPainter())),
            child,
          ],
        ),
      ),
    );
  }
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final shortest = size.shortestSide;
    _glow(
      canvas,
      Offset(size.width * 0.12, size.height * 0.14),
      shortest * 0.78,
      AppColors.ambientBlue,
    );
    _glow(
      canvas,
      Offset(size.width * 0.88, size.height * 0.82),
      shortest * 0.82,
      AppColors.ambientWarm,
    );
    _glow(
      canvas,
      Offset(size.width * 0.62, size.height * 0.32),
      shortest * 0.62,
      AppColors.ambientMint,
    );
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientPainter oldDelegate) => false;
}

/// Translucent frosted panel with a light rim and soft shadow.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppSpacing.radiusLg),
    ),
    this.blurSigma = 16,
    this.tintTop = AppColors.glassTint,
    this.tintBottom = AppColors.glassTintSoft,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color tintTop;
  final Color tintBottom;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[tintTop, tintBottom],
        ),
        border: Border.all(color: AppColors.glassEdge),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    final Widget glass;
    if (blurSigma > 0) {
      glass = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: content,
        ),
      );
    } else {
      glass = ClipRRect(borderRadius: borderRadius, child: content);
    }

    if (!showShadow) {
      return glass;
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.glassShadow,
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: glass,
    );
  }
}

/// Frosted replacement for [Card] used by dressee screens.
///
/// Set [useBlur] to false for cards inside scrolling lists; they keep the
/// translucent gradient and rim without a per-card [BackdropFilter].
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.useBlur = true});

  final Widget child;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(blurSigma: useBlur ? 16 : 0, child: child);
  }
}

/// Floating frosted bar used for bottom navigation.
class GlassBar extends StatelessWidget {
  const GlassBar({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
  });

  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      // Shadow sits outside the clip so the rounded corners keep it.
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.glassShadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x99FFFFFF), Color(0x66FFFFFF)],
                ),
                border: Border.all(color: AppColors.glassEdge),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted surface for modal bottom sheets.
class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xF2FFFFFF), Color(0xD9FFFFFF)],
            ),
            border: Border(
              top: BorderSide(color: AppColors.glassEdge, width: 1.2),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Blurred backdrop for [AppBar.flexibleSpace].
Widget glassAppBarBackdrop() {
  return ClipRect(
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xCCFFFFFF), Color(0x80FFFFFF)],
          ),
          border: Border(bottom: BorderSide(color: AppColors.glassEdge)),
        ),
        child: SizedBox.expand(),
      ),
    ),
  );
}
