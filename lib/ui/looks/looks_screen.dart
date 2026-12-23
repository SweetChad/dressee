import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local_data_changes.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/data/local/photo_storage.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/domain/recommendation/outfit_feedback.dart';
import 'package:dressee/domain/recommendation/recommendation.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/domain/utils/id_generator.dart';
import 'package:dressee/services/share/outfit_share_payload.dart';
import 'package:dressee/services/share/share_service.dart';
import 'package:dressee/ui/context/context_selector.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:dressee/ui/wardrobe/photo_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'add_outfit_sheet.dart';
import 'slide_away_bar.dart';

/// Recommendations screen showing saved and freshly generated outfits.
class LooksScreen extends StatefulWidget {
  const LooksScreen({
    super.key,
    required this.recommendationService,
    required this.wardrobe,
    this.initialContext = const OutfitContext(),
    this.library,
    this.shareService,
    this.photoPicker,
    this.photoStorage,
    this.preferences,
    this.dataChanges,
  });

  final RecommendationService recommendationService;
  final WardrobeRepository wardrobe;
  final OutfitContext initialContext;
  final LibraryRepository? library;
  final ShareService? shareService;
  final PhotoPicker? photoPicker;
  final PhotoStorage? photoStorage;
  final PreferenceRepository? preferences;
  final LocalDataChanges? dataChanges;

  @override
  State<LooksScreen> createState() => _LooksScreenState();
}

class _LooksScreenState extends State<LooksScreen>
    with TickerProviderStateMixin {
  late OutfitContext _context;
  List<Recommendation>? _recommendations;
  Map<String, String> _itemNames = const <String, String>{};
  Map<String, String> _outfitNames = const <String, String>{};
  Map<String, OutfitVerdict> _verdicts = const <String, OutfitVerdict>{};
  Object? _error;
  bool _loading = true;
  late final AnimationController _menuAnim = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 200),
  );
  late final AnimationController _expandAnim = AnimationController(
    vsync: this,
    value: 0,
    duration: const Duration(milliseconds: 200),
  );
  bool _menuVisible = true;
  bool _panelExpanded = false;
  late Widget _contextSelector;
  double? _lastListPixels;
  double _downAccum = 0;
  double _upAccum = 0;

  static const _hideAfterPx = 60.0;
  static const _showAfterPx = 24.0;

  /// Smallest panel height that still fits the selector's fixed header and
  /// the Apply button. Persistent banners (for example the storage fallback
  /// warning) shrink the body, and a purely fractional height would push the
  /// fixed rows out of bounds.
  static const _minContextPanelHeight = 112.0;

  @override
  void initState() {
    super.initState();
    _context = widget.initialContext;
    _contextSelector = _buildContextSelector();
    widget.dataChanges?.addListener(_onDataChanged);
    _load();
  }

  Widget _buildContextSelector() {
    return Column(
      children: <Widget>[
        Expanded(
          child: ContextSelector(
            initial: _context,
            onChanged: _onContextChanged,
            onConfirmed: _onContextConfirmed,
            isExpanded: _panelExpanded,
            onToggleExpanded: _togglePanelExpanded,
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  @override
  void dispose() {
    widget.dataChanges?.removeListener(_onDataChanged);
    _menuAnim.dispose();
    _expandAnim.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (!mounted) {
      return;
    }
    _load();
  }

  void _togglePanelExpanded() {
    final expanded = !_panelExpanded;
    setState(() {
      _panelExpanded = expanded;
      _contextSelector = _buildContextSelector();
    });
    _expandAnim.animateTo(expanded ? 1 : 0, curve: Curves.easeOutCubic);
  }

  void _setMenuVisible(bool visible) {
    if (visible == _menuVisible) {
      return;
    }
    _menuVisible = visible;
    _menuAnim.animateTo(visible ? 1 : 0, curve: Curves.easeOutCubic);
  }

  /// Hides the menu while the feed scrolls down and brings it back as soon
  /// as the user starts scrolling up. The context panel scrolls separately
  /// and never reaches this listener.
  bool _onListScroll(ScrollNotification notification) {
    if (notification.depth != 0) {
      return false;
    }
    if (notification is ScrollStartNotification) {
      _lastListPixels = notification.metrics.pixels;
      return false;
    }
    if (notification is! ScrollUpdateNotification) {
      return false;
    }
    final pixels = notification.metrics.pixels;
    final last = _lastListPixels;
    _lastListPixels = pixels;
    if (last == null) {
      return false;
    }
    final delta = pixels - last;
    if (delta > 0) {
      _upAccum = 0;
      _downAccum += delta;
      if (_downAccum >= _hideAfterPx && _menuVisible) {
        _setMenuVisible(false);
      }
    } else if (delta < 0) {
      _downAccum = 0;
      _upAccum -= delta;
      if (_upAccum >= _showAfterPx && !_menuVisible) {
        _setMenuVisible(true);
      }
    }
    return false;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final recommendations = await widget.recommendationService.recommend(
        _context,
      );
      final items = await widget.wardrobe.getAll();
      final savedOutfits = await widget.recommendationService.outfits.getAll();
      var verdicts = const <String, OutfitVerdict>{};
      final preferences = widget.preferences;
      if (preferences != null) {
        try {
          final feedback = await preferences.getAll();
          verdicts = <String, OutfitVerdict>{
            for (final entry in feedback) entry.combinationKey: entry.verdict,
          };
        } on Object catch (_) {
          verdicts = const <String, OutfitVerdict>{};
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _recommendations = recommendations;
        _itemNames = <String, String>{
          for (final item in items) item.id: item.name,
        };
        _outfitNames = <String, String>{
          for (final outfit in savedOutfits) outfit.id: outfit.name,
        };
        _verdicts = verdicts;
        _loading = false;
      });
      await _markShown(recommendations);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _onContextChanged(OutfitContext context) {
    setState(() {
      _context = context;
      _contextSelector = _buildContextSelector();
    });
  }

  void _onContextConfirmed(OutfitContext context) {
    setState(() {
      _context = context;
      _contextSelector = _buildContextSelector();
    });
    _load();
  }

  Future<Outfit> _resolveOutfit(
    Recommendation recommendation,
    DateTime now,
  ) async {
    final outfitId = recommendation.outfitId;
    if (outfitId != null) {
      final saved = await widget.recommendationService.outfits.getById(
        outfitId,
      );
      if (saved != null) {
        return saved;
      }
    }
    final outfit = Outfit(
      id: newEntityId('generated'),
      name: 'Новый образ',
      itemIds: recommendation.itemIds,
      context: _context,
      createdAt: now,
      source: OutfitSource.generated,
    );
    await widget.recommendationService.outfits.save(outfit);
    return outfit;
  }

  /// Records the display time of saved outfits so recommendations can put
  /// recently shown looks at the end of the list.
  Future<void> _markShown(List<Recommendation> recommendations) async {
    final outfits = widget.recommendationService.outfits;
    final ids = <String>[
      for (final recommendation in recommendations)
        if (recommendation.outfitId != null) recommendation.outfitId!,
    ];
    if (ids.isEmpty) {
      return;
    }
    final now = DateTime.now();
    if (outfits is BatchOutfitRepository) {
      try {
        await (outfits as BatchOutfitRepository).markManyShown(ids, now);
      } on Object catch (_) {
        // A missing or read-only outfit must not break the recommendations.
      }
      return;
    }
    for (final outfitId in ids) {
      try {
        await outfits.markShown(outfitId, now);
      } on Object catch (_) {
        // A missing or read-only outfit must not break the recommendations.
      }
    }
  }

  Future<void> _openAddOutfit() async {
    final List<WardrobeItem> items;
    try {
      items = await widget.wardrobe.getAll();
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Не удалось загрузить вещи');
      return;
    }
    if (!mounted) {
      return;
    }
    if (items.isEmpty) {
      _showMessage('Сначала добавьте вещи в гардероб');
      return;
    }
    final outfit = await showModalBottomSheet<Outfit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => AddOutfitSheet(
        items: items,
        context: _context,
        photoPicker: widget.photoPicker,
        photoStorage: widget.photoStorage,
      ),
    );
    if (outfit == null) {
      return;
    }
    try {
      await widget.recommendationService.outfits.save(outfit);
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Не удалось сохранить образ');
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    _showMessage('Образ сохранён');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addFavorite(Recommendation recommendation) async {
    final library = widget.library;
    if (library == null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = DateTime.now();
      final outfit = await _resolveOutfit(recommendation, now);
      final favorite = outfit.copyWith(favorite: true);
      await widget.recommendationService.outfits.save(favorite);
      await library.addFavorite(favorite);
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Добавлено в избранное')),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            storageErrorMessage(error, 'Не удалось добавить в избранное'),
          ),
        ),
      );
    }
  }

  Future<void> _addToHistory(Recommendation recommendation) async {
    final library = widget.library;
    if (library == null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = DateTime.now();
      final outfit = await _resolveOutfit(recommendation, now);
      await library.addToHistory(outfit, now);
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Добавлено в историю')),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            storageErrorMessage(error, 'Не удалось добавить в историю'),
          ),
        ),
      );
    }
  }

  Future<void> _share(Recommendation recommendation) async {
    final shareService = widget.shareService;
    if (shareService == null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final outfit = await _resolveOutfit(recommendation, DateTime.now());
      final payload = buildOutfitSharePayload(outfit);
      final result = await shareService.share(payload);
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text(result.message ?? 'Не удалось поделиться')),
      );
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось поделиться')),
      );
    }
  }

  Future<void> _setVerdict(
    Recommendation recommendation,
    OutfitVerdict verdict,
  ) async {
    final preferences = widget.preferences;
    if (preferences == null) {
      return;
    }
    try {
      await preferences.save(
        OutfitFeedback(
          itemIds: recommendation.itemIds,
          verdict: verdict,
          updatedAt: DateTime.now(),
        ),
      );
    } on Object catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Не удалось сохранить оценку');
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
    if (!mounted) {
      return;
    }
    _showMessage(
      verdict == OutfitVerdict.like
          ? 'Учтём: образ нравится'
          : 'Учтём: образ не нравится',
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              SlideAwayBar(
                key: const Key('looks-appbar'),
                animation: _menuAnim,
                child: AppBar(
                  primary: false,
                  flexibleSpace: glassAppBarBackdrop(),
                  title: const Text('Образы'),
                  actions: [
                    IconButton(
                      key: const Key('looks-add-outfit'),
                      onPressed: _openAddOutfit,
                      tooltip: 'Добавить образ',
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                    ),
                    IconButton(
                      key: const Key('looks-refresh'),
                      onPressed: _load,
                      tooltip: 'Обновить образы',
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      children: <Widget>[
                        AnimatedBuilder(
                          animation: Listenable.merge(<Listenable>[
                            _menuAnim,
                            _expandAnim,
                          ]),
                          builder: (context, child) {
                            final fractionHeight =
                                constraints.maxHeight *
                                (0.2 + 0.45 * _expandAnim.value);
                            final targetHeight =
                                fractionHeight < _minContextPanelHeight
                                ? (_minContextPanelHeight >
                                          constraints.maxHeight
                                      ? constraints.maxHeight
                                      : _minContextPanelHeight)
                                : fractionHeight;
                            return SizedBox(
                              key: const Key('looks-context-panel'),
                              width: double.infinity,
                              height: targetHeight * _menuAnim.value,
                              child: ClipRect(
                                child: OverflowBox(
                                  alignment: Alignment.topCenter,
                                  minHeight: targetHeight,
                                  maxHeight: targetHeight,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: _contextSelector,
                        ),
                        Expanded(
                          child: NotificationListener<ScrollNotification>(
                            onNotification: _onListScroll,
                            child: _buildContent(),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('looks-loading')),
      );
    }
    if (_error != null) {
      return _LooksErrorState(onRetry: _load);
    }
    final recommendations = _recommendations ?? const <Recommendation>[];
    if (recommendations.isEmpty) {
      return const _LooksEmptyState();
    }
    return ListView.separated(
      key: const Key('looks-list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: recommendations.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final recommendation = recommendations[index];
        final verdict = _verdicts[combinationKeyFor(recommendation.itemIds)];
        return _LookCard(
          index: index,
          recommendation: recommendation,
          itemNames: _itemNames,
          savedName: _outfitNames[recommendation.outfitId],
          isLiked: verdict == OutfitVerdict.like,
          isDisliked: verdict == OutfitVerdict.dislike,
          onLike: widget.preferences == null
              ? null
              : () => _setVerdict(recommendation, OutfitVerdict.like),
          onDislike: widget.preferences == null
              ? null
              : () => _setVerdict(recommendation, OutfitVerdict.dislike),
          onFavorite: widget.library == null
              ? null
              : () => _addFavorite(recommendation),
          onHistory: widget.library == null
              ? null
              : () => _addToHistory(recommendation),
          onShare: widget.shareService == null
              ? null
              : () => _share(recommendation),
        );
      },
    );
  }
}

class _LookCard extends StatelessWidget {
  const _LookCard({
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSaved = recommendation.outfitId != null;
    final itemLabels = recommendation.itemIds
        .map((id) => itemNames[id] ?? id)
        .toList(growable: false);

    return GlassCard(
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
                    savedName ??
                        (isSaved ? 'Сохранённый образ' : 'Новый образ'),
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
                    'Оценка стиля: ${recommendation.styleScore}',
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
            if (recommendation.reasons.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Причины',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final reason in recommendation.reasons)
                Padding(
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
                        child: Text(reason, style: theme.textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
            ],
            if (onLike != null ||
                onDislike != null ||
                onFavorite != null ||
                onHistory != null ||
                onShare != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  if (onLike != null)
                    TextButton.icon(
                      key: Key('looks-like-$index'),
                      onPressed: onLike,
                      icon: Icon(
                        isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                        size: 18,
                      ),
                      label: const Text('Нравится'),
                    ),
                  if (onDislike != null)
                    TextButton.icon(
                      key: Key('looks-dislike-$index'),
                      onPressed: onDislike,
                      icon: Icon(
                        isDisliked
                            ? Icons.thumb_down
                            : Icons.thumb_down_outlined,
                        size: 18,
                      ),
                      label: const Text('Не нравится'),
                    ),
                  if (onFavorite != null)
                    TextButton(
                      key: Key('looks-favorite-$index'),
                      onPressed: onFavorite,
                      child: const Text('В избранное'),
                    ),
                  if (onHistory != null)
                    TextButton(
                      key: Key('looks-history-$index'),
                      onPressed: onHistory,
                      child: const Text('В историю'),
                    ),
                  if (onShare != null)
                    TextButton(
                      key: Key('looks-share-$index'),
                      onPressed: onShare,
                      child: const Text('Поделиться'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LooksEmptyState extends StatelessWidget {
  const _LooksEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('looks-empty'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.auto_awesome_outlined,
              size: AppSpacing.xxl * 2,
              color: AppColors.border,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Пока нет образов', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Добавьте вещи в гардероб и обновите рекомендации.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _LooksErrorState extends StatelessWidget {
  const _LooksErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('looks-error'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.cloud_off_outlined,
              size: AppSpacing.xxl * 2,
              color: AppColors.danger,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Не удалось подобрать образы',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Попробуйте ещё раз.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('looks-retry'),
              onPressed: onRetry,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}
