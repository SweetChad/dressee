import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:dressee/ui/looks/look_card.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the full-screen look detail as a morph of the tapped feed card.
///
/// [index] must match the feed card so both [Hero] widgets share a tag and
/// the card visibly grows from its feed position and returns back to it.
/// With [morph] disabled (reduced motion) no hero flight happens and the
/// page swaps with a near-instant fade instead.
Future<void> openLookDetail(
  BuildContext context, {
  required int index,
  required Recommendation recommendation,
  required Map<String, String> itemNames,
  String? savedName,
  bool isLiked = false,
  bool isDisliked = false,
  VoidCallback? onLike,
  VoidCallback? onDislike,
  VoidCallback? onFavorite,
  VoidCallback? onHistory,
  VoidCallback? onShare,
  OutfitContext outfitContext = const OutfitContext(),
  bool morph = true,
}) {
  return Navigator.of(context).push(
    LookDetailRoute(
      index: index,
      recommendation: recommendation,
      itemNames: itemNames,
      savedName: savedName,
      isLiked: isLiked,
      isDisliked: isDisliked,
      onLike: onLike,
      onDislike: onDislike,
      onFavorite: onFavorite,
      onHistory: onHistory,
      onShare: onShare,
      outfitContext: outfitContext,
      morph: morph,
    ),
  );
}

class LookDetailRoute extends PageRoute<void> {
  LookDetailRoute({
    required this.index,
    required this.recommendation,
    required this.itemNames,
    this.savedName,
    this.isLiked = false,
    this.isDisliked = false,
    this.onLike,
    this.onDislike,
    this.onFavorite,
    this.onHistory,
    this.onShare,
    this.outfitContext = const OutfitContext(),
    this.morph = true,
  });

  final int index;
  final Recommendation recommendation;
  final Map<String, String> itemNames;
  final String? savedName;
  final bool isLiked;
  final bool isDisliked;
  final VoidCallback? onLike;
  final VoidCallback? onDislike;
  final VoidCallback? onFavorite;
  final VoidCallback? onHistory;
  final VoidCallback? onShare;
  final OutfitContext outfitContext;
  final bool morph;

  String get heroTag => lookCardHeroTag(index);

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      Duration(milliseconds: morph ? 360 : 1);

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: morph ? 300 : 1);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _LookDetailPage(route: this);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: morph ? Curves.easeOutCubic : Curves.linear,
    );
    return FadeTransition(opacity: curved, child: child);
  }
}

class _LookDetailPage extends StatefulWidget {
  const _LookDetailPage({required this.route});

  final LookDetailRoute route;

  @override
  State<_LookDetailPage> createState() => _LookDetailPageState();
}

class _LookDetailPageState extends State<_LookDetailPage> {
  static const double _dismissDistance = 120.0;
  static const double _dismissVelocity = 700.0;

  late bool _liked = widget.route.isLiked;
  late bool _disliked = widget.route.isDisliked;
  bool _closing = false;

  final ScrollController _scrollController = ScrollController();
  int? _dragPointer;
  double? _dragStartY;
  double? _lastMoveY;
  double? _lastMoveTime;
  double _dragVelocity = 0;
  double _dragOffset = 0;
  bool _dragging = false;
  bool _dragAllowed = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing) {
      return;
    }
    _closing = true;
    Navigator.of(context).maybePop();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_closing || _dragPointer != null) {
      return;
    }
    final atTop =
        !_scrollController.hasClients ||
        _scrollController.position.pixels <= 0;
    _dragPointer = event.pointer;
    _dragStartY = event.position.dy;
    _lastMoveY = event.position.dy;
    _lastMoveTime = event.timeStamp.inMicroseconds.toDouble();
    _dragVelocity = 0;
    _dragOffset = 0;
    _dragging = false;
    _dragAllowed = atTop;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _dragPointer || _dragStartY == null) {
      return;
    }
    final dy = event.position.dy - _dragStartY!;
    if (!_dragAllowed || dy <= 0) {
      if (dy < 0) {
        _dragAllowed = false;
      }
      return;
    }
    final now = event.timeStamp.inMicroseconds.toDouble();
    final lastTime = _lastMoveTime;
    final lastY = _lastMoveY;
    if (lastTime != null && lastY != null) {
      final seconds = (now - lastTime) / 1000000;
      if (seconds >= 0.008) {
        _dragVelocity = (event.position.dy - lastY) / seconds;
      }
    }
    _lastMoveTime = now;
    _lastMoveY = event.position.dy;
    if (dy > 4) {
      _dragging = true;
      setState(() => _dragOffset = dy);
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _dragPointer) {
      return;
    }
    final offset = _dragOffset;
    final velocity = _dragVelocity;
    final wasDragging = _dragging;
    _dragPointer = null;
    _dragStartY = null;
    _lastMoveY = null;
    _lastMoveTime = null;
    _dragVelocity = 0;
    _dragAllowed = false;
    if (wasDragging &&
        !_closing &&
        (offset >= _dismissDistance || velocity >= _dismissVelocity)) {
      _close();
      return;
    }
    if (_dragOffset != 0 || _dragging) {
      setState(() {
        _dragOffset = 0;
        _dragging = false;
      });
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _dragPointer) {
      return;
    }
    _dragPointer = null;
    _dragStartY = null;
    _lastMoveY = null;
    _lastMoveTime = null;
    _dragVelocity = 0;
    _dragAllowed = false;
    if (_dragOffset != 0 || _dragging) {
      setState(() {
        _dragOffset = 0;
        _dragging = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final theme = Theme.of(context);
    final motionDisabled = MediaQuery.disableAnimationsOf(context);

    final card = LookCard(
      index: route.index,
      recommendation: route.recommendation,
      itemNames: route.itemNames,
      savedName: route.savedName,
      isLiked: _liked,
      isDisliked: _disliked,
      onLike: route.onLike == null
          ? null
          : () {
              route.onLike!.call();
              if (mounted) {
                setState(() {
                  _liked = true;
                  _disliked = false;
                });
              }
            },
      onDislike: route.onDislike == null
          ? null
          : () {
              route.onDislike!.call();
              if (mounted) {
                setState(() {
                  _disliked = true;
                  _liked = false;
                });
              }
            },
      onFavorite: route.onFavorite,
      onHistory: route.onHistory,
      onShare: route.onShare,
    );

    final anchoredCard = route.morph && !motionDisabled
        ? Hero(
            tag: route.heroTag,
            child: Material(color: Colors.transparent, child: card),
          )
        : card;

    final contextChips = <String>[
      seasonLabel(route.outfitContext.season),
      weatherLabel(route.outfitContext.weather),
      dayPartLabel(route.outfitContext.dayPart),
      occasionLabel(route.outfitContext.occasion),
    ];

    final scaffold = Scaffold(
      key: const Key('look-detail'),
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: <Widget>[
            SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  anchoredCard,
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    context.l10n.selectionContext,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final label in contextChips)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            label,
                            style: theme.textTheme.labelMedium,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(height: MediaQuery.of(context).padding.bottom),
                ],
              ),
            ),
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.sm,
              child: GlassPanel(
                blurSigma: 0,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                showShadow: false,
                child: IconButton(
                  key: const Key('look-detail-close'),
                  autofocus: true,
                  tooltip: context.l10n.close,
                  onPressed: _close,
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): _close,
        },
        child: GlassBackground(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _dragOffset),
            duration: motionDisabled || _dragging
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, offset, child) {
              return Transform.translate(
                offset: Offset(0, offset),
                child: child,
              );
            },
            child: scaffold,
          ),
        ),
      ),
    );
  }
}
