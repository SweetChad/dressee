import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One quick action in the lower menu.
class LowerMenuAction {
  const LowerMenuAction({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

/// Floating quick-action menu anchored above the bottom navigation bar.
///
/// The opener is an add button that rotates into a close icon while a glass
/// panel with quick actions springs out from the bottom right. Tapping the
/// scrim, the opener again, Escape or the system back button dismisses it.
/// Focus is trapped inside the open menu and returns to the opener on
/// dismissal. With reduced motion enabled the panel swaps instantly without
/// spring overshoot or rotation.
class LowerMenu extends StatefulWidget {
  const LowerMenu({
    super.key,
    required this.open,
    required this.actions,
    required this.onOpen,
    required this.onClose,
    required this.onActionSelected,
    this.baseBottomOffset = 92.0,
    this.showOpenerButton = true,
  });

  final bool open;
  final List<LowerMenuAction> actions;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final ValueChanged<LowerMenuAction> onActionSelected;

  /// Distance from the bottom edge to the floating button, covering the
  /// persistent navigation bar. Keyboard insets push the menu above them.
  final double baseBottomOffset;

  /// Whether the menu draws its own floating add button.
  ///
  /// Set to `false` when the opener lives elsewhere, for example as the last
  /// destination of the bottom navigation bar. In that mode the scrim stops at
  /// the top of the bar (so the bar stays visible and tappable) and the panel
  /// sits just above it, aligned to the right edge.
  final bool showOpenerButton;

  @override
  State<LowerMenu> createState() => _LowerMenuState();
}

class _LowerMenuState extends State<LowerMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final FocusScopeNode _scopeNode = FocusScopeNode(
    debugLabel: 'lower-menu-scope',
    traversalEdgeBehavior: TraversalEdgeBehavior.parentScope,
  );
  final FocusNode _fabFocusNode = FocusNode(debugLabel: 'lower-menu-fab');
  late final List<FocusNode> _actionFocusNodes = <FocusNode>[
    for (final action in widget.actions)
      FocusNode(debugLabel: 'lower-menu-action-${action.id}'),
  ];

  bool get _motionDisabled =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void dispose() {
    _controller.dispose();
    _scopeNode.dispose();
    _fabFocusNode.dispose();
    for (final node in _actionFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LowerMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) {
      return;
    }
    _scopeNode.traversalEdgeBehavior = widget.open
        ? TraversalEdgeBehavior.closedLoop
        : TraversalEdgeBehavior.parentScope;
    if (_motionDisabled) {
      _controller.value = widget.open ? 1 : 0;
    } else if (widget.open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    if (widget.open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.open) {
          return;
        }
        if (_actionFocusNodes.isNotEmpty) {
          _actionFocusNodes.first.requestFocus();
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.open || !widget.showOpenerButton) {
          return;
        }
        _fabFocusNode.requestFocus();
      });
    }
  }

  void _select(LowerMenuAction action) {
    widget.onClose();
    widget.onActionSelected(action);
  }

  double _tileProgress(int index, double progress, bool motionDisabled) {
    if (motionDisabled) {
      return progress;
    }
    final start = 0.08 + index * 0.06;
    final end = math.min(1.0, start + 0.58);
    return Interval(
      start,
      end,
      curve: Curves.easeOutCubic,
    ).transform(progress.clamp(0.0, 1.0));
  }

  Widget _buildTile(
    BuildContext context,
    LowerMenuAction action,
    int index,
    double progress,
    bool motionDisabled,
  ) {
    final theme = Theme.of(context);
    final reveal = _tileProgress(index, progress, motionDisabled);
    final tile = Material(
      color: AppColors.glassTintSoft,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        key: Key('lower-menu-action-${action.id}'),
        focusNode: _actionFocusNodes[index],
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        focusColor: AppColors.accent.withValues(alpha: 0.16),
        onTap: () => _select(action),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(action.icon, size: 20, color: AppColors.accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  action.label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (motionDisabled) {
      return tile;
    }
    return Transform.translate(
      offset: Offset(0, 10 * (1 - reveal)),
      child: Opacity(
        opacity: reveal.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.92 + 0.08 * reveal, child: tile),
      ),
    );
  }

  Widget _buildPanel(
    BuildContext context,
    double progress,
    bool motionDisabled,
    double maxHeight,
  ) {
    final panelValue = motionDisabled
        ? progress
        : Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    final panelScale = motionDisabled ? 1.0 : 0.86 + 0.14 * panelValue;
    final panelOpacity = motionDisabled ? 1.0 : progress.clamp(0.0, 1.0);
    return Transform.scale(
      scale: panelScale,
      alignment: Alignment.bottomRight,
      child: Opacity(
        opacity: panelOpacity,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 360, maxHeight: maxHeight),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: 'Быстрые действия',
            child: GlassPanel(
              key: const Key('lower-menu-panel'),
              padding: const EdgeInsets.all(AppSpacing.sm),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              blurSigma: 18,
              child: SingleChildScrollView(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final tileWidth =
                        (constraints.maxWidth - AppSpacing.sm) / 2;
                    return Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        for (var i = 0; i < widget.actions.length; i++)
                          SizedBox(
                            width: tileWidth,
                            child: _buildTile(
                              context,
                              widget.actions[i],
                              i,
                              progress,
                              motionDisabled,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final motionDisabled = _motionDisabled;
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final fabBottom = math.max(
      media.padding.bottom + widget.baseBottomOffset,
      keyboardInset > 0 ? keyboardInset + AppSpacing.lg : 0.0,
    );
    const fabSize = 56.0;
    final showButton = widget.showOpenerButton;
    final panelBottom = showButton
        ? fabBottom + fabSize + AppSpacing.md
        : fabBottom + AppSpacing.sm;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (widget.open) {
            widget.onClose();
          }
        },
      },
      child: FocusScope(
        node: _scopeNode,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final panelMaxHeight = math.max(
              0.0,
              math.min(
                420.0,
                constraints.maxHeight - panelBottom - AppSpacing.lg,
              ),
            );
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final progress = motionDisabled
                    ? (widget.open ? 1.0 : 0.0)
                    : _controller.value;
                final showOverlay = widget.open || progress > 0;
                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (showOverlay)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        bottom: showButton ? 0 : fabBottom,
                        child: IgnorePointer(
                          ignoring: !widget.open,
                          child: GestureDetector(
                            key: const Key('lower-menu-scrim'),
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.open ? widget.onClose : null,
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: 10 * progress,
                                sigmaY: 10 * progress,
                              ),
                              child: ColoredBox(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.22 * progress,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (showOverlay)
                      Positioned(
                        left: AppSpacing.lg,
                        right: AppSpacing.lg,
                        bottom: panelBottom,
                        child: IgnorePointer(
                          ignoring: !widget.open,
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: _buildPanel(
                              context,
                              progress,
                              motionDisabled,
                              panelMaxHeight,
                            ),
                          ),
                        ),
                      ),
                    if (showButton)
                      Positioned(
                        right: AppSpacing.lg,
                        bottom: fabBottom,
                        child: FloatingActionButton(
                          key: const Key('lower-menu-button'),
                          heroTag: null,
                          focusNode: _fabFocusNode,
                          tooltip: widget.open
                              ? 'Закрыть меню'
                              : 'Быстрые действия',
                          onPressed: widget.open
                              ? widget.onClose
                              : widget.onOpen,
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              final angle = motionDisabled
                                  ? (widget.open ? 1.0 : 0.0)
                                  : _controller.value;
                              return Transform.rotate(
                                angle: angle * math.pi / 4,
                                child: child,
                              );
                            },
                            child: const Icon(Icons.add),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
