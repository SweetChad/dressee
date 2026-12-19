import 'package:dressee/ui/theme/glass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'GlassBar floats: margin 12, full radius, softer gradient, rim and shadow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GlassBar(child: const SizedBox(height: 56))),
        ),
      );
      final padding = tester.widget<Padding>(
        find
            .descendant(of: find.byType(GlassBar), matching: find.byType(Padding))
            .first,
      );
      expect(padding.padding, const EdgeInsets.fromLTRB(12, 0, 12, 12));

      final clip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byType(GlassBar),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(
        (clip.borderRadius as BorderRadius).topLeft,
        const Radius.circular(28),
      );

      final boxes = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(GlassBar),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((w) => w.decoration as BoxDecoration)
          .toList();
      expect(boxes.any((d) => (d.boxShadow?.isNotEmpty ?? false)), isTrue);
      final glass = boxes.firstWhere((d) => d.gradient != null);
      final colors = (glass.gradient! as LinearGradient).colors;
      expect(colors.first.a, closeTo(0x99 / 255, 0.001));
      expect(colors.last.a, closeTo(0x66 / 255, 0.001));
      expect(glass.border, isA<Border>());
      final border = glass.border! as Border;
      expect(border.top.width, 1);
      expect(border.bottom.width, 1);
      expect(border.left.width, 1);
      expect(border.right.width, 1);
    },
  );
}
