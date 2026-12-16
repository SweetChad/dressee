import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local.dart';
import 'package:dressee/domain/recommendation/recommendation_service.dart';
import 'package:dressee/services/share/stub_share_service.dart';
import 'package:dressee/ui/looks/looks_screen.dart';
import 'package:dressee/ui/profile/profile_screen.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:dressee/ui/wardrobe/wardrobe_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await createPlatformLocalStorage();
  runApp(
    DresseeApp(
      wardrobe: LocalWardrobeRepository(storage: storage),
      outfits: LocalOutfitRepository(storage: storage),
      library: LocalLibraryRepository(storage: storage),
    ),
  );
}

/// Root widget of the dressee app.
class DresseeApp extends StatelessWidget {
  DresseeApp({
    super.key,
    WardrobeRepository? wardrobe,
    OutfitRepository? outfits,
    LibraryRepository? library,
  }) : wardrobe = wardrobe ?? InMemoryWardrobeRepository(),
       outfits = outfits ?? InMemoryOutfitRepository(),
       library = library ?? InMemoryLibraryRepository();

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final LibraryRepository library;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'dressee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: _RootShell(
        wardrobe: wardrobe,
        outfits: outfits,
        library: library,
      ),
    );
  }
}

class _RootShell extends StatefulWidget {
  const _RootShell({
    required this.wardrobe,
    required this.outfits,
    required this.library,
  });

  final WardrobeRepository wardrobe;
  final OutfitRepository outfits;
  final LibraryRepository library;

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  late final RecommendationService _recommendations;
  late final List<Widget> _pages;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _recommendations = RecommendationService(
      wardrobe: widget.wardrobe,
      outfits: widget.outfits,
    );
    _pages = [
      WardrobeScreen(repository: widget.wardrobe),
      LooksScreen(
        recommendationService: _recommendations,
        wardrobe: widget.wardrobe,
        library: widget.library,
        shareService: StubShareService(),
      ),
      ProfileScreen(library: widget.library, outfits: widget.outfits),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checkroom_outlined),
            selectedIcon: Icon(Icons.checkroom),
            label: 'Гардероб',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Образы',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}
