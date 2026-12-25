import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Hero tag shared by the feed card and the full-screen look detail.
String lookCardHeroTag(int index) => 'look-card-$index';

/// Glass card with one look: title, style score, items and reasons.
///
/// The same widget is shown in the recommendations feed and inside the
/// full-screen look detail, so the card morph between them keeps a single
/// visual anchor.
class LookCard extends StatefulWidget {
  const LookCard({
    super.key,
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
    this.onTap,
    this.focusNode,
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
  final VoidCallback? onTap;
  final FocusNode? focusNode;

  @override
  State<LookCard> createState() => _LookCardState();
}

class _LookCardState extends State<LookCard> {
  static const double _tapSlop = 8.0;

  final GlobalKey _actionsKey = GlobalKey();
  int? _pointer;
  Offset? _downPosition;
  bool _cancelled = false;
  bool _pressed = false;

  bool _isInsideActions(Offset globalPosition) {
    final box = _actionsKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return false;
    }
    final local = box.globalToLocal(globalPosition);
    return (Offset.zero & box.size).contains(local);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (widget.onTap == null || _pointer != null) {
      return;
    }
    if (_isInsideActions(event.position)) {
      return;
    }
    _pointer = event.pointer;
    _downPosition = event.position;
    _cancelled = false;
    setState(() => _pressed = true);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _downPosition == null) {
      return;
    }
    if ((event.position - _downPosition!).distance > _tapSlop) {
      _cancelled = true;
      if (_pressed) {
        setState(() => _pressed = false);
      }
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    final shouldActivate = !_cancelled && widget.onTap != null;
    _resetPointer();
    if (shouldActivate) {
      widget.onTap!.call();
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    _resetPointer();
  }

  void _resetPointer() {
    _pointer = null;
    _downPosition = null;
    _cancelled = false;
    if (_pressed && mounted) {
      setState(() => _pressed = false);
    }
  }

  Widget _buildReason(ThemeData theme, {required String text, int? delta}) {
    final hasDelta = delta != null && delta != 0;
    final deltaColor = delta != null && delta < 0
        ? AppColors.danger
        : AppColors.successText;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(
              Icons.circle,
              size: AppSpacing.xs,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium),
          ),
          if (hasDelta) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            Text(
              delta > 0 ? '+$delta' : '$delta',
              style: theme.textTheme.labelMedium?.copyWith(
                color: deltaColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recommendation = widget.recommendation;
    final index = widget.index;
    final isSaved = recommendation.outfitId != null;
    final itemLabels = recommendation.itemIds
        .map((id) => widget.itemNames[id] ?? id)
        .toList(growable: false);
    final hasActions =
        widget.onLike != null ||
        widget.onDislike != null ||
        widget.onFavorite != null ||
        widget.onHistory != null ||
        widget.onShare != null;

    Widget card = GlassCard(
      key: Key('looks-item-$index'),
      useBlur: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    widget.savedName ??
                        (isSaved ? context.l10n.savedOutfit : context.l10n.newOutfitTitle),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  key: Key('looks-score-$index'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    context.l10n.styleScoreLabel(recommendation.styleScore),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final label in itemLabels)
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
                    child: Text(label, style: theme.textTheme.labelMedium),
                  ),
              ],
            ),
            if (recommendation.contributions.isNotEmpty ||
                recommendation.reasons.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.reasons,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (recommendation.contributions.isNotEmpty)
                for (final contribution in recommendation.contributions)
                  _buildReason(
                    theme,
                    text: contribution.text,
                    delta: contribution.delta,
                  )
              else
                for (final reason in recommendation.reasons)
                  _buildReason(theme, text: reason),
            ],
            if (hasActions) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                key: _actionsKey,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  if (widget.onLike != null)
                    TextButton.icon(
                      key: Key('looks-like-$index'),
                      onPressed: widget.onLike,
                      icon: Icon(
                        widget.isLiked
                            ? Icons.thumb_up
                            : Icons.thumb_up_outlined,
                        size: 18,
                      ),
                      label: Text(context.l10n.like),
                    ),
                  if (widget.onDislike != null)
                    TextButton.icon(
                      key: Key('looks-dislike-$index'),
                      onPressed: widget.onDislike,
                      icon: Icon(
                        widget.isDisliked
                            ? Icons.thumb_down
                            : Icons.thumb_down_outlined,
                        size: 18,
                      ),
                      label: Text(context.l10n.dislike),
                    ),
                  if (widget.onFavorite != null)
                    TextButton(
                      key: Key('looks-favorite-$index'),
                      onPressed: widget.onFavorite,
                      child: Text(context.l10n.addToFavorites),
                    ),
                  if (widget.onHistory != null)
                    TextButton(
                      key: Key('looks-history-$index'),
                      onPressed: widget.onHistory,
                      child: Text(context.l10n.addToHistory),
                    ),
                  if (widget.onShare != null)
                    TextButton(
                      key: Key('looks-share-$index'),
                      onPressed: widget.onShare,
                      child: Text(context.l10n.share),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    if (widget.onTap == null) {
      return card;
    }

    final motionDisabled = MediaQuery.disableAnimationsOf(context);
    card = AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: motionDisabled
          ? Duration.zero
          : const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: card,
    );
    card = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: card,
    );
    return FocusableActionDetector(
      key: Key('looks-card-$index'),
      focusNode: widget.focusNode,
      mouseCursor: SystemMouseCursors.click,
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap!();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        onTap: widget.onTap,
        child: card,
      ),
    );
  }
}
