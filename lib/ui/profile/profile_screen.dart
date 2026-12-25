import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/backup_service.dart';
import 'package:dressee/data/local/local_data_changes.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/data/preferences/backup_reminder_repository.dart';
import 'package:dressee/data/repositories/outfit_repository.dart';
import 'package:dressee/data/repositories/wardrobe_repository.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/services/backup/backup_file_service.dart';
import 'package:dressee/domain/models/models.dart';
import 'package:dressee/ui/common/labels.dart';
import 'package:dressee/ui/theme/app_colors.dart';
import 'package:dressee/ui/theme/app_spacing.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:dressee/ui/wardrobe/photo_preview.dart';
import 'package:material_ui/material_ui.dart';

import 'outfit_details_sheet.dart';

/// Profile screen showing the user's saved outfits, favorites and history.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.library,
    this.outfits,
    this.wardrobe,
    this.backupService,
    this.backupFiles,
    this.backupReminders,
    this.onBackupCreated,
    this.dataChanges,
  });

  final LibraryRepository library;
  final OutfitRepository? outfits;
  final WardrobeRepository? wardrobe;
  final BackupService? backupService;
  final BackupFileService? backupFiles;
  final BackupReminderRepository? backupReminders;
  final VoidCallback? onBackupCreated;
  final LocalDataChanges? dataChanges;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final BackupFileService _backupFiles =
      widget.backupFiles ?? createBackupFileService();
  List<Outfit>? _favorites;
  List<HistoryEntry>? _history;
  List<Outfit>? _outfits;
  Map<String, String> _itemNames = const <String, String>{};
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.dataChanges?.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    widget.dataChanges?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (!mounted) {
      return;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final favorites = await widget.library.getFavorites();
      final history = await widget.library.getHistory();
      final outfits = widget.outfits == null
          ? const <Outfit>[]
          : await widget.outfits!.getAll();
      var itemNames = const <String, String>{};
      final wardrobe = widget.wardrobe;
      if (wardrobe != null) {
        try {
          final items = await wardrobe.getAll();
          itemNames = <String, String>{
            for (final item in items) item.id: item.name,
          };
        } on Object catch (_) {
          itemNames = const <String, String>{};
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _favorites = favorites;
        _history = history;
        _outfits = outfits;
        _itemNames = itemNames;
        _loading = false;
      });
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

  Future<void> _openOutfitDetails(Outfit outfit, {DateTime? shownAt}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => OutfitDetailsSheet(
        outfit: outfit,
        itemNames: _itemNames,
        shownAt: shownAt,
      ),
    );
  }

  Future<void> _removeFavorite(String outfitId) async {
    try {
      await widget.library.removeFavorite(outfitId);
    } on Object catch (error) {
      if (mounted) {
        _showBackupMessage(
          storageErrorMessage(error, context.l10n.errorRemoveFavorite),
        );
      }
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _clearHistory() async {
    try {
      await widget.library.clearHistory();
    } on Object catch (error) {
      if (mounted) {
        _showBackupMessage(
          storageErrorMessage(error, context.l10n.errorClearHistory),
        );
      }
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _exportBackup() async {
    try {
      final export = await widget.backupService!.exportArchive();
      final saved = await _backupFiles.exportBackup(export.bytes);
      if (saved) {
        try {
          await widget.backupReminders?.recordBackupCreated(DateTime.now());
          widget.onBackupCreated?.call();
        } on Object catch (_) {
          // A reminder bookkeeping failure must not hide the backup success.
        }
      }
      if (!mounted) return;
      final skipped = export.skippedPhotos.length;
      _showBackupMessage(switch ((saved, skipped)) {
        (false, _) => context.l10n.errorSaveFile,
        (true, 0) => context.l10n.backupSaved,
        (true, final count) => context.l10n.backupSavedWithoutPhotos(count),
      });
    } on Object catch (_) {
      if (mounted) _showBackupMessage(context.l10n.errorCreateBackup);
    }
  }

  Future<void> _importBackup() async {
    try {
      final contents = await _backupFiles.importBackup();
      if (!mounted || contents == null) return;
      widget.backupService!.validateArchive(contents);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => GlassPanel(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppSpacing.radiusLg),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: AlertDialog(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            insetPadding: EdgeInsets.zero,
            title: Text(context.l10n.replaceDataTitle),
            content: Text(
              context.l10n.replaceDataBody,
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(context.l10n.cancel),
              ),
              FilledButton(
                key: const Key('backup-import-confirm'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(context.l10n.replace),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      final result = await widget.backupService!.importArchive(contents);
      if (!mounted) return;
      _showBackupMessage(
        context.l10n.importedSummary(result.wardrobeCount, result.outfitCount),
      );
      await _load();
    } on FormatException catch (error) {
      if (mounted) {
        _showBackupMessage(error.message.toString());
      }
    } on Object catch (_) {
      if (mounted) {
        _showBackupMessage(context.l10n.errorImportBackup);
      }
    }
  }

  void _showBackupMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _glassScaffold({
    required PreferredSizeWidget appBar,
    required Widget body,
  }) {
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: body,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return _glassScaffold(
        appBar: AppBar(
          flexibleSpace: glassAppBarBackdrop(),
          title: Text(context.l10n.tabProfile),
        ),
        body: const Center(
          child: CircularProgressIndicator(key: Key('profile-loading')),
        ),
      );
    }
    if (_error != null) {
      return _glassScaffold(
        appBar: AppBar(
          flexibleSpace: glassAppBarBackdrop(),
          title: Text(context.l10n.tabProfile),
        ),
        body: _ErrorState(onRetry: _load),
      );
    }
    final hasOutfits = widget.outfits != null;
    return DefaultTabController(
      length: hasOutfits ? 3 : 2,
      child: _glassScaffold(
        appBar: AppBar(
          flexibleSpace: glassAppBarBackdrop(),
          title: Text(context.l10n.tabProfile),
          actions: widget.backupService == null
              ? null
              : <Widget>[
                  PopupMenuButton<String>(
                    key: const Key('backup-menu'),
                    tooltip: context.l10n.backupTooltip,
                    icon: const Icon(Icons.backup_outlined),
                    onSelected: (action) {
                      if (action == 'export') _exportBackup();
                      if (action == 'import') _importBackup();
                    },
                    itemBuilder: (_) => <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        key: const Key('backup-export'),
                        value: 'export',
                        child: Text(context.l10n.saveBackup),
                      ),
                      PopupMenuItem<String>(
                        key: const Key('backup-import'),
                        value: 'import',
                        child: Text(context.l10n.restoreFromFile),
                      ),
                    ],
                  ),
                ],
          bottom: TabBar(
            tabs: <Widget>[
              Tab(text: context.l10n.tabFavorites),
              Tab(text: context.l10n.tabHistory),
              if (hasOutfits) Tab(text: context.l10n.tabLooks),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _buildFavorites(),
            _buildHistory(),
            if (hasOutfits) _buildOutfits(),
          ],
        ),
      ),
    );
  }

  Widget _buildOutfits() {
    final outfits = _outfits ?? const <Outfit>[];
    if (outfits.isEmpty) {
      return _EmptyState(
        key: const Key('outfits-empty'),
        icon: Icons.checkroom_outlined,
        title: context.l10n.favoritesEmptyTitle,
        subtitle: context.l10n.favoritesEmptyBody,
      );
    }
    return ListView.separated(
      key: const Key('outfits-list'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: outfits.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final outfit = outfits[index];
        return _OutfitCard(
          outfit: outfit,
          itemCount: outfit.itemIds.length,
          onTap: () => _openOutfitDetails(outfit),
        );
      },
    );
  }

  Widget _buildFavorites() {
    final favorites = _favorites ?? const <Outfit>[];
    if (favorites.isEmpty) {
      return _EmptyState(
        key: const Key('favorites-empty'),
        icon: Icons.favorite_border,
        title: context.l10n.favoritesTabEmptyTitle,
        subtitle: context.l10n.favoritesTabEmptyBody,
      );
    }
    return ListView.separated(
      key: const Key('favorites-list'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: favorites.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final outfit = favorites[index];
        return _FavoriteCard(
          outfit: outfit,
          itemCount: outfit.itemIds.length,
          onTap: () => _openOutfitDetails(outfit),
          onRemove: () => _removeFavorite(outfit.id),
        );
      },
    );
  }

  Widget _buildHistory() {
    final history = _history ?? const <HistoryEntry>[];
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const Key('history-clear'),
              onPressed: _clearHistory,
              child: Text(
                context.l10n.clearHistory,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        Expanded(
          child: history.isEmpty
              ? _EmptyState(
                  key: const Key('history-empty'),
                  icon: Icons.history,
                  title: context.l10n.historyEmptyTitle,
                  subtitle: context.l10n.historyEmptyBody,
                )
              : ListView.separated(
                  key: const Key('history-list'),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: history.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final entry = history[index];
                    return _HistoryCard(
                      entry: entry,
                      itemCount: entry.outfit.itemIds.length,
                      onTap: () => _openOutfitDetails(
                        entry.outfit,
                        shownAt: entry.shownAt,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.outfit,
    required this.itemCount,
    required this.onTap,
    required this.onRemove,
  });

  final Outfit outfit;
  final int itemCount;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _TappableOutfitCard(
      cardKey: Key('favorite-item-${outfit.id}'),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(outfit.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _formatDate(outfit.createdAt),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _outfitSummary(outfit, itemCount),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
          IconButton(
            key: Key('favorite-remove-${outfit.id}'),
            onPressed: onRemove,
            tooltip: context.l10n.removeFromFavoritesTooltip,
            icon: const Icon(Icons.delete_outline),
            color: AppColors.danger,
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.itemCount,
    required this.onTap,
  });

  final HistoryEntry entry;
  final int itemCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _TappableOutfitCard(
      cardKey: Key('history-item-${entry.outfit.id}'),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(entry.outfit.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _formatDateTime(entry.shownAt),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _outfitSummary(entry.outfit, itemCount),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(Icons.chevron_right, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _OutfitCard extends StatelessWidget {
  const _OutfitCard({
    required this.outfit,
    required this.itemCount,
    required this.onTap,
  });

  final Outfit outfit;
  final int itemCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _TappableOutfitCard(
      cardKey: Key('outfit-item-${outfit.id}'),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (outfit.photoPath != null) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: SizedBox(
                width: 72,
                height: 72,
                child: PhotoPreview(
                  key: Key('outfit-photo-${outfit.id}'),
                  path: outfit.photoPath!,
                  semanticLabel: context.l10n.outfitPhotoWithName(outfit.name),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(outfit.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _formatDate(outfit.createdAt),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _outfitSummary(outfit, itemCount),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(Icons.chevron_right, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _TappableOutfitCard extends StatelessWidget {
  const _TappableOutfitCard({
    required this.cardKey,
    required this.onTap,
    required this.child,
  });

  final Key cardKey;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      key: cardKey,
      useBlur: false,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: child,
          ),
        ),
      ),
    );
  }
}

String _outfitSummary(Outfit outfit, int itemCount) {
  return '${seasonLabel(outfit.context.season)} · '
      '${dayPartLabel(outfit.context.dayPart)} · '
      '${appStrings.itemsCountLabel(itemCount)}';
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: AppSpacing.xxl * 2, color: AppColors.border),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('profile-error'),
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
              context.l10n.errorLoadProfile,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.tryAgain,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              key: const Key('profile-retry'),
              onPressed: onRetry,
              child: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

String _formatDate(DateTime date) =>
    '${_twoDigits(date.day)}.${_twoDigits(date.month)}.${date.year}';

String _formatDateTime(DateTime date) =>
    '${_formatDate(date)} ${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
