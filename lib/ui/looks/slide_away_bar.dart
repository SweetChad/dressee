import 'package:material_ui/material_ui.dart';

/// AppBar slot that slides the bar away as [animation] goes to 0.
///
/// [preferredSize] tracks the animation for callers that place it in a
/// scaffold slot; its internal [AnimatedBuilder] lets it collapse smoothly
/// without rebuilding the surrounding screen on every tick.
class SlideAwayBar extends StatelessWidget implements PreferredSizeWidget {
  const SlideAwayBar({
    super.key,
    required this.animation,
    required this.child,
  });

  /// 1 — bar visible, 0 — bar hidden.
  final Animation<double> animation;

  /// The bar itself, normally an [AppBar] at natural toolbar height.
  final Widget child;

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight * animation.value);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final value = animation.value;
        return SizedBox(
          height: kToolbarHeight * value,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: kToolbarHeight,
              child: Transform.translate(
                offset: Offset(0, -kToolbarHeight * (1 - value)),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
