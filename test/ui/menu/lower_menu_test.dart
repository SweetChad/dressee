import 'package:dressee/ui/menu/lower_menu.dart';
import 'package:dressee/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const List<LowerMenuAction> _actions = <LowerMenuAction>[
  LowerMenuAction(id: 'add-item', label: 'Добавить вещь', icon: Icons.add),
  LowerMenuAction(
    id: 'refresh-looks',
    label: 'Обновить образы',
    icon: Icons.auto_awesome,
  ),
  LowerMenuAction(
    id: 'evaluate-look',
    label: 'Оценить образ',
    icon: Icons.grade_outlined,
  ),
  LowerMenuAction(id: 'backup', label: 'Бэкап', icon: Icons.backup_outlined),
];

class _MenuHost extends StatefulWidget {
  const _MenuHost({required this.selected});

  final List<String> selected;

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
            actions: _actions,
            onOpen: () => setState(() => _open = true),
            onClose: () => setState(() => _open = false),
            onActionSelected: (action) {
              widget.selected.add(action.id);
            },
          ),
        ],
      ),
    );
  }
}

Future<void> _pumpMenu(
  WidgetTester tester, {
  List<String>? selected,
  bool disableAnimations = false,
  double keyboardInset = 0,
}) async {
  final list = selected ?? <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) {
        final media = MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
          viewInsets: EdgeInsets.only(bottom: keyboardInset),
        );
        return MediaQuery(data: media, child: child!);
      },
      home: _MenuHost(selected: list),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('lower-menu-button')));
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
}

void main() {
  testWidgets('starts closed and opens on tap with focus on the first action', (
    tester,
  ) async {
    await _pumpMenu(tester);

    expect(find.byKey(const Key('lower-menu-button')), findsOneWidget);
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(find.byKey(const Key('lower-menu-scrim')), findsNothing);
    expect(find.byKey(const Key('lower-menu-action-add-item')), findsNothing);

    await _openMenu(tester);

    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    expect(find.byKey(const Key('lower-menu-scrim')), findsOneWidget);
    for (final action in _actions) {
      expect(
        find.byKey(Key('lower-menu-action-${action.id}')),
        findsOneWidget,
      );
    }
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'lower-menu-action-add-item',
    );
  });

  testWidgets('tapping the scrim dismisses the menu and restores focus', (
    tester,
  ) async {
    await _pumpMenu(tester);
    await _openMenu(tester);

    await tester.tapAt(const Offset(24, 24));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(find.byKey(const Key('lower-menu-scrim')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
  });

  testWidgets('tapping an action reports it, closes and restores focus', (
    tester,
  ) async {
    final selected = <String>[];
    await _pumpMenu(tester, selected: selected);
    await _openMenu(tester);

    await tester.tap(find.byKey(const Key('lower-menu-action-refresh-looks')));
    await tester.pumpAndSettle();

    expect(selected, <String>['refresh-looks']);
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
  });

  testWidgets('keyboard opens with Enter, focuses the menu, Escape closes', (
    tester,
  ) async {
    await _pumpMenu(tester);

    await _tab(tester);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'lower-menu-action-add-item',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
  });

  testWidgets('keyboard Tab and Enter activate a quick action', (
    tester,
  ) async {
    final selected = <String>[];
    await _pumpMenu(tester, selected: selected);
    await _openMenu(tester);

    await _tab(tester);
    await _tab(tester);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'lower-menu-action-evaluate-look',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(selected, <String>['evaluate-look']);
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
  });

  testWidgets('focus stays trapped inside the open menu', (tester) async {
    await _pumpMenu(tester);
    await _openMenu(tester);

    final seen = <String>[];
    for (var i = 0; i < 6; i++) {
      await _tab(tester);
      seen.add(FocusManager.instance.primaryFocus?.debugLabel ?? '');
    }

    expect(seen.every((label) => label.startsWith('lower-menu-')), isTrue);
    expect(seen, contains('lower-menu-fab'));
    expect(seen, contains('lower-menu-action-add-item'));
  });

  testWidgets('reversing mid-flight lands on the final state cleanly', (
    tester,
  ) async {
    await _pumpMenu(tester);
    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pump(const Duration(milliseconds: 90));
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pump(const Duration(milliseconds: 70));
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'lower-menu-action-add-item',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion swaps the menu without animation overshoot', (
    tester,
  ) async {
    await _pumpMenu(tester, disableAnimations: true);

    await tester.tap(find.byKey(const Key('lower-menu-button')));
    await tester.pump();
    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'lower-menu-action-add-item',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byKey(const Key('lower-menu-panel')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
    expect(tester.takeException(), isNull);
  });

  testWidgets('dismisses cleanly while the keyboard is visible', (
    tester,
  ) async {
    await _pumpMenu(tester, keyboardInset: 240);
    await _openMenu(tester);

    final panel = find.byKey(const Key('lower-menu-panel'));
    expect(panel, findsOneWidget);
    final panelRect = tester.getRect(panel);
    final fabRect = tester.getRect(find.byKey(const Key('lower-menu-button')));
    expect(panelRect.bottom, lessThanOrEqualTo(fabRect.top));
    expect(fabRect.bottom, lessThanOrEqualTo(600 - 240 - 16 + 0.5));

    await tester.tapAt(const Offset(24, 24));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'lower-menu-fab');
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a 320 px wide screen without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpMenu(tester);
    await _openMenu(tester);

    expect(find.byKey(const Key('lower-menu-panel')), findsOneWidget);
    for (final action in _actions) {
      expect(
        find.byKey(Key('lower-menu-action-${action.id}')),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
