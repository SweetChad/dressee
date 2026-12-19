import 'package:material_ui/material_ui.dart';

class DresseeShell extends StatefulWidget {
  const DresseeShell({super.key});

  @override
  State<DresseeShell> createState() => _DresseeShellState();
}

class _DresseeShellState extends State<DresseeShell> {
  int _selectedIndex = 0;

  static const _pages = <Widget>[
    _PlaceholderPage(
      key: Key('wardrobe-page'),
      title: 'Гардероб',
      description: 'Здесь появятся ваши вещи.',
    ),
    _PlaceholderPage(
      key: Key('looks-page'),
      title: 'Образы',
      description: 'Здесь появятся готовые образы.',
    ),
    _PlaceholderPage(
      key: Key('evaluation-page'),
      title: 'Оценка',
      description: 'Здесь вы оцените свой образ.',
    ),
    _PlaceholderPage(
      key: Key('profile-page'),
      title: 'Профиль',
      description: 'Здесь будут настройки и избранное.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: _pages),
      ),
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
            icon: Icon(Icons.grade_outlined),
            selectedIcon: Icon(Icons.grade),
            label: 'Оценка',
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
