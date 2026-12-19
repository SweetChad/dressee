import 'package:dressee/ui/looks/slide_away_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Harness extends StatefulWidget {
  const _Harness({required this.shown});

  final bool shown;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: widget.shown ? 1 : 0,
    );
    // Mirror LooksScreen: rebuild the tree on every tick so the scaffold
    // re-reads the animated `preferredSize`.
    _controller.addListener(_onTick);
  }

  void _onTick() => setState(() {});

  @override
  void didUpdateWidget(covariant _Harness oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shown != widget.shown) {
      _controller.animateTo(
        widget.shown ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: SlideAwayBar(
          key: const Key('slide-bar'),
          animation: _controller,
          child: AppBar(title: const Text('Образы')),
        ),
        body: const Text('тело'),
      ),
    );
  }
}

void main() {
  Future<void> pumpHarness(WidgetTester tester, {required bool shown}) async {
    await tester.pumpWidget(_Harness(shown: shown));
    await tester.pumpAndSettle();
  }

  testWidgets('takes full toolbar height when visible', (tester) async {
    await pumpHarness(tester, shown: true);

    expect(tester.getSize(find.byKey(const Key('slide-bar'))).height, kToolbarHeight);
    expect(
      tester.widget<SlideAwayBar>(find.byKey(const Key('slide-bar'))).preferredSize.height,
      kToolbarHeight,
    );
  });

  testWidgets('collapses to zero when hidden and restores back', (tester) async {
    await pumpHarness(tester, shown: true);

    await pumpHarness(tester, shown: false);
    expect(tester.getSize(find.byKey(const Key('slide-bar'))).height, 0);
    expect(
      tester.widget<SlideAwayBar>(find.byKey(const Key('slide-bar'))).preferredSize.height,
      0,
    );

    await pumpHarness(tester, shown: true);
    expect(tester.getSize(find.byKey(const Key('slide-bar'))).height, kToolbarHeight);
  });
}
