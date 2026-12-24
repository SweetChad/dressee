import 'package:dressee/ui/menu/lower_menu.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _MenuHost extends StatefulWidget {
  const _MenuHost();

  @override
  State<_MenuHost> createState() => _MenuHostState();
}

class _MenuHostState extends State<_MenuHost> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const ColoredBox(color: Color(0xFFF7F5F2)),
          LowerMenu(
            open: _open,
            actions: const <LowerMenuAction>[
              LowerMenuAction(
                id: 'add-item',
                label: 'Добавить вещь',
                icon: Icons.add,
              ),
            ],
            onOpen: () => setState(() => _open = true),
            onClose: () => setState(() => _open = false),
            onActionSelected: (_) {},
          ),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('menu scrim animates opacity without a backdrop blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const _MenuHost()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();

    final scrim = find.byKey(const Key('lower-menu-scrim'));
    expect(scrim, findsOneWidget);
    expect(
      find.descendant(of: scrim, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('lower-menu-panel')),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
  });
}
