import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/l10n/l10n.dart';
import 'package:dressee/services/backup/backup_file_service.dart';
import 'package:dressee/services/backup/backup_reminder_policy.dart';
import 'package:dressee/services/recognition/local_recognition_service.dart';
import 'package:dressee/services/recognition/recognition_service.dart';
import 'package:dressee/services/share/platform_share_service.dart';
import 'package:dressee/ui/common/storage_fallback_banner.dart';
import 'package:dressee/ui/evaluation/evaluation_screen.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/menu/lower_menu.dart';
import 'package:dressee/ui/profile/backup_reminder_banner.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/theme/glass.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await createPlatformLocalStorage();
  final photoStorage = await createPlatformPhotoStorage();
  final schemaNotices = SchemaVersionNotifier();
  final dataChanges = LocalDataChanges();
  final errorLog = LocalErrorLog();
  runApp(
    DresseeApp(
      wardrobe: LocalWardrobeRepository(
        storage: storage,
        schemaNotices: schemaNotices,
        changes: dataChanges,
      ),
      outfits: LocalOutfitRepository(
        storage: storage,
        schemaNotices: schemaNotices,
        changes: dataChanges,
      ),
      library: LocalLibraryRepository(
        storage: storage,
        schemaNotices: schemaNotices,
        changes: dataChanges,
      ),
      photoStorage: photoStorage,
      preferences: LocalPreferenceRepository(
        storage: storage,
        schemaNotices: schemaNotices,
        changes: dataChanges,
      ),
      backupService: BackupService(storage: storage, changes: dataChanges),
      recognition: LocalRecognitionService(),
      storage: storage,
      schemaNotices: schemaNotices,
      dataChanges: dataChanges,
      errorLog: errorLog,
    ),
  );
}

/// Routes uncaught Flutter and platform errors into [log].
///
/// Returns a callback that restores the previous handlers, so tests and hot
/// restart do not stack global hooks.
VoidCallback dresseeErrorReporting(LocalErrorLog log) {
  final previousFlutterError = FlutterError.onError;
  final previousPlatformError = PlatformDispatcher.instance.onError;

  FlutterError.onError = (details) {
    log.record(
      details.library ?? 'Flutter',
      details: details.exceptionAsString(),
    );
    if (previousFlutterError != null) {
      previousFlutterError(details);
    } else {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    // Log only: keep the error unhandled so platform tooling still sees it.
    log.record('Platform', details: error.toString());
    return previousPlatformError?.call(error, stack) ?? false;
  };

  return () {
    FlutterError.onError = previousFlutterError;
    PlatformDispatcher.instance.onError = previousPlatformError;
  };
}

/// Installs [dresseeErrorReporting] for the lifetime of the subtree.
///
/// Kept separate from [DresseeApp] so widget tests can verify the global
/// handlers without a full app (the test binding resets them per frame).
class DresseeAppLog extends StatefulWidget {
  const DresseeAppLog({super.key, required this.log, required this.child});

  final LocalErrorLog log;
  final Widget child;

  @override
  State<DresseeAppLog> createState() => _DresseeAppLogState();
}

class _DresseeAppLogState extends State<DresseeAppLog> {
  late VoidCallback _stop;

  @override
  void initState() {
    super.initState();
    _stop = dresseeErrorReporting(widget.log);
  }

  @override
  void didUpdateWidget(covariant DresseeAppLog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.log != widget.log) {
      _stop();
      _stop = dresseeErrorReporting(widget.log);
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Root widget of the dressee app.
class DresseeApp extends StatelessWidget {
  DresseeApp({
    super.key,
    WardrobeRepository? wardrobe,
    OutfitRepository? outfits,
    LibraryRepository? library,
    PhotoStorage? photoStorage,
    PreferenceRepository? preferences,
    BackupService? backupService,
    this.backupFiles,
    this.recognition,
    this.storage,
    this.schemaNotices,
    this.dataChanges,
    LocalErrorLog? errorLog,
  }) : wardrobe = wardrobe ?? InMemoryWardrobeRepository(),
       outfits = outfits ?? InMemoryOutfitRepository(),
       library = library ?? InMemoryLibraryRepository(),
       photoStorage = photoStorage ?? const PassthroughPhotoStorage(),
       preferences = preferences ?? InMemoryPreferenceRepository(),
       backupService =
           backupService ?? BackupService(storage: InMemoryLocalStorage()),
       errorLog = errorLog ?? LocalErrorLog();

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final LibraryRepository library;
  final PhotoStorage photoStorage;
  final PreferenceRepository preferences;
  final BackupService backupService;
  final BackupFileService? backupFiles;
  final RecognitionService? recognition;
  final LocalStorage? storage;
  final SchemaVersionNotifier? schemaNotices;
  final LocalDataChanges? dataChanges;
  final LocalErrorLog errorLog;

  @override
  Widget build(BuildContext context) {
    return DresseeAppLog(
      log: errorLog,
      child: _buildApp(context),
    );
  }

  Widget _buildApp(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(),
      home: _RootShell(
        wardrobe: wardrobe,
        outfits: outfits,
        library: library,
        photoStorage: photoStorage,
        preferences: preferences,
        backupService: backupService,
        backupFiles: backupFiles,
        recognition: recognition,
        storage: storage,
        schemaNotices: schemaNotices,
        dataChanges: dataChanges,
        errorLog: errorLog,
      ),
    );
  }
}

class _RootShell extends StatefulWidget {
  const _RootShell({
    required this.wardrobe,
    required this.outfits,
    required this.library,
    required this.photoStorage,
    required this.preferences,
    required this.backupService,
    required this.recognition,
    required this.errorLog,
    this.backupFiles,
    this.storage,
    this.schemaNotices,
    this.dataChanges,
  });

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final LibraryRepository library;
  final PhotoStorage photoStorage;
  final PreferenceRepository preferences;
  final BackupService backupService;
  final BackupFileService? backupFiles;
  final RecognitionService? recognition;
  final LocalStorage? storage;
  final SchemaVersionNotifier? schemaNotices;
  final LocalDataChanges? dataChanges;
  final LocalErrorLog errorLog;

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  late final RecommendationService _recommendations;
  late final List<Widget> _pages;
  int _selectedIndex = 0;
  bool _recoveryNotified = false;
  bool _showBackupReminder = false;
  bool _backupReminderDismissed = false;
  bool _schemaNoticeScheduled = false;
  bool _menuOpen = false;

  /// Index of the add button in the bottom bar. It is the last destination and
  /// does not switch a tab: it only opens or closes the quick-action menu.
  static const int _addDestinationIndex = 4;
  final ValueNotifier<int> _addItemTrigger = ValueNotifier<int>(0);
  final ValueNotifier<int> _refreshLooksTrigger = ValueNotifier<int>(0);
  List<LowerMenuAction> get _menuActions => <LowerMenuAction>[
    LowerMenuAction(
      id: 'add-item',
      label: appStrings.menuAddItem,
      icon: Icons.add,
    ),
    LowerMenuAction(
      id: 'refresh-looks',
      label: appStrings.menuRefreshLooks,
      icon: Icons.auto_awesome,
    ),
    LowerMenuAction(
      id: 'evaluate-look',
      label: appStrings.menuEvaluateLook,
      icon: Icons.grade_outlined,
    ),
    LowerMenuAction(
      id: 'backup',
      label: appStrings.menuBackup,
      icon: Icons.backup_outlined,
    ),
  ];

  BackupReminderRepository? get _backupReminders {
    final preferences = widget.preferences;
    return preferences is BackupReminderRepository
        ? preferences as BackupReminderRepository
        : null;
  }

  @override
  void initState() {
    super.initState();
    final storage = widget.storage;
    if (storage is FallbackInMemoryLocalStorage) {
      widget.errorLog.record(
        appStrings.storageUnavailableLog,
        details: storage.reason,
      );
    }
    if (storage is RecoverableLocalStorage) {
      storage.setRecoveryListener(_onStorageRecovered);
    }
    final schemaNotices = widget.schemaNotices;
    if (schemaNotices != null) {
      schemaNotices.addListener(_onSchemaVersionBlocked);
      if (schemaNotices.hasBlockedKeys) {
        _scheduleSchemaNotice();
      }
    }
    _recommendations = RecommendationService(
      wardrobe: widget.wardrobe,
      outfits: widget.outfits,
      preferences: widget.preferences,
    );
    _pages = [
      WardrobeScreen(
        repository: widget.wardrobe,
        outfits: widget.outfits,
        photoStorage: widget.photoStorage,
        recognition: widget.recognition,
        dataChanges: widget.dataChanges,
        hideAddButton: true,
        addItemTrigger: _addItemTrigger,
        library: widget.library,
      ),
      LooksScreen(
        recommendationService: _recommendations,
        wardrobe: widget.wardrobe,
        library: widget.library,
        shareService: createPlatformShareService(),
        photoStorage: widget.photoStorage,
        preferences: widget.preferences,
        dataChanges: widget.dataChanges,
        refreshTrigger: _refreshLooksTrigger,
      ),
      EvaluationScreen(
        wardrobe: widget.wardrobe,
        outfits: widget.outfits,
        dataChanges: widget.dataChanges,
      ),
      ProfileScreen(
        library: widget.library,
        outfits: widget.outfits,
        wardrobe: widget.wardrobe,
        backupService: widget.backupService,
        backupFiles: widget.backupFiles,
        backupReminders: _backupReminders,
        onBackupCreated: _refreshBackupReminder,
        dataChanges: widget.dataChanges,
      ),
    ];
    _refreshBackupReminder();
  }

  Future<void> _refreshBackupReminder() async {
    final reminders = _backupReminders;
    if (reminders == null) {
      if (mounted && _showBackupReminder) {
        setState(() => _showBackupReminder = false);
      }
      return;
    }
    try {
      final items = await widget.wardrobe.getAll();
      final settings = await reminders.getBackupReminderSettings();
      final shouldShow =
          !_backupReminderDismissed &&
          BackupReminderPolicy.shouldShow(
            settings: settings,
            items: items,
            now: DateTime.now(),
          );
      if (!mounted) {
        return;
      }
      if (_showBackupReminder != shouldShow) {
        setState(() => _showBackupReminder = shouldShow);
      }
    } on Object catch (_) {
      if (mounted && _showBackupReminder) {
        setState(() => _showBackupReminder = false);
      }
    }
  }

  Future<void> _snoozeBackupReminder() async {
    final reminders = _backupReminders;
    if (reminders != null) {
      try {
        await reminders.snoozeBackupReminder(
          DateTime.now().add(BackupReminderPolicy.snoozeDuration),
        );
      } on Object catch (_) {
        // Hiding the banner for this session still keeps the app usable.
      }
    }
    if (mounted) {
      setState(() => _showBackupReminder = false);
    }
  }

  void _dismissBackupReminder() {
    setState(() {
      _backupReminderDismissed = true;
      _showBackupReminder = false;
    });
  }

  void _onStorageRecovered() {
    if (_recoveryNotified) {
      return;
    }
    _recoveryNotified = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.dataRestoredFromBackup)),
      );
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _onSchemaVersionBlocked(String key) {
    _scheduleSchemaNotice();
  }

  void _scheduleSchemaNotice() {
    if (_schemaNoticeScheduled) {
      return;
    }
    _schemaNoticeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _schemaNoticeScheduled = false;
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.dataFromNewerVersion),
        ),
      );
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    widget.schemaNotices?.removeListener(_onSchemaVersionBlocked);
    final storage = widget.storage;
    if (storage is RecoverableLocalStorage) {
      storage.setRecoveryListener(null);
    }
    _addItemTrigger.dispose();
    _refreshLooksTrigger.dispose();
    super.dispose();
  }

  void _openMenu() {
    if (_menuOpen) {
      return;
    }
    setState(() => _menuOpen = true);
  }

  void _closeMenu() {
    if (!_menuOpen) {
      return;
    }
    setState(() => _menuOpen = false);
  }

  void _onMenuAction(LowerMenuAction action) {
    setState(() {
      _menuOpen = false;
      switch (action.id) {
        case 'add-item':
          _selectedIndex = 0;
        case 'refresh-looks':
          _selectedIndex = 1;
        case 'evaluate-look':
          _selectedIndex = 2;
        case 'backup':
          _selectedIndex = 3;
      }
    });
    _refreshBackupReminder();
    if (action.id == 'add-item') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _addItemTrigger.value += 1;
        }
      });
    } else if (action.id == 'refresh-looks') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _refreshLooksTrigger.value += 1;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final storageFallback = widget.storage is FallbackInMemoryLocalStorage;
    final backupBanner = _showBackupReminder
        ? BackupReminderBanner(
            onSnooze: _snoozeBackupReminder,
            onDismiss: _dismissBackupReminder,
          )
        : null;
    final scaffold = Scaffold(
      body: Column(
        children: <Widget>[
          if (storageFallback) const StorageFallbackBanner(),
          if (backupBanner != null)
            storageFallback
                ? MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: backupBanner,
                  )
                : backupBanner,
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: storageFallback || _showBackupReminder,
              child: IndexedStack(index: _selectedIndex, children: _pages),
            ),
          ),
        ],
      ),
      bottomNavigationBar: GlassBar(
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          selectedIndex: _menuOpen ? _addDestinationIndex : _selectedIndex,
          onDestinationSelected: (index) {
            if (index == _addDestinationIndex) {
              if (_menuOpen) {
                _closeMenu();
              } else {
                _openMenu();
              }
              return;
            }
            setState(() {
              _selectedIndex = index;
              _menuOpen = false;
            });
            _refreshBackupReminder();
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.checkroom_outlined),
              selectedIcon: const Icon(Icons.checkroom),
              label: context.l10n.tabWardrobe,
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: const Icon(Icons.auto_awesome),
              label: context.l10n.tabLooks,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grade_outlined),
              selectedIcon: const Icon(Icons.grade),
              label: context.l10n.tabEvaluation,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: context.l10n.tabProfile,
            ),
            NavigationDestination(
              key: const Key('lower-menu-button'),
              icon: const Icon(Icons.add_circle_outline),
              selectedIcon: const Icon(Icons.close),
              label: context.l10n.actionAdd,
            ),
          ],
        ),
      ),
    );
    return PopScope(
      canPop: !_menuOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _menuOpen) {
          _closeMenu();
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          scaffold,
          LowerMenu(
            open: _menuOpen,
            actions: _menuActions,
            showOpenerButton: false,
            onOpen: _openMenu,
            onClose: _closeMenu,
            onActionSelected: _onMenuAction,
          ),
        ],
      ),
    );
  }
}
