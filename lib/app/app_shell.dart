import 'package:dressee/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class DresseeShell extends StatefulWidget {
  const DresseeShell({super.key});

  @override
  State<DresseeShell> createState() => _DresseeShellState();
}

class _DresseeShellState extends State<DresseeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = <Widget>[
      _PlaceholderPage(
        key: const Key('wardrobe-page'),
        title: l10n.tabWardrobe,
        description: l10n.tabWardrobePlaceholder,
      ),
      _PlaceholderPage(
        key: const Key('looks-page'),
        title: l10n.tabLooks,
        description: l10n.tabLooksPlaceholder,
      ),
      _PlaceholderPage(
        key: const Key('evaluation-page'),
        title: l10n.tabEvaluation,
        description: l10n.tabEvaluationPlaceholder,
      ),
      _PlaceholderPage(
        key: const Key('profile-page'),
        title: l10n.tabProfile,
        description: l10n.tabProfilePlaceholder,
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.checkroom_outlined),
            selectedIcon: const Icon(Icons.checkroom),
            label: l10n.tabWardrobe,
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome),
            label: l10n.tabLooks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.grade_outlined),
            selectedIcon: const Icon(Icons.grade),
            label: l10n.tabEvaluation,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.tabProfile,
          ),
        ],
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    super.key,
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(description),
        ],
      ),
    );
  }
}
