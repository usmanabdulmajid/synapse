@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

import 'support/golden_support.dart';

const Size _surface = Size(540, 240);

Widget _bar() => GlassNavBar(
  items: const [
    GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
    GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
    GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
  ],
  selectedIndex: 0,
  onSelect: (_) {},
  onAddNote: () {},
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureGoldenDirectory();
    await loadTestFonts();
  });

  for (final brightness in Brightness.values) {
    final mode = brightness.name;
    final base = brightness == Brightness.light
        ? SynapseTheme.light
        : SynapseTheme.dark;

    testWidgets('the glass bar golden — $mode', (tester) async {
      final shadowsWere = debugDisableShadows;
      debugDisableShadows = false;
      try {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: base,
            home: Scaffold(
              body: Center(
                child: RepaintBoundary(
                  key: goldenSurface,
                  child: SizedBox.fromSize(
                    size: _surface,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: _Checkers()),
                        Align(alignment: Alignment.bottomCenter, child: _bar()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byKey(goldenSurface),
          matchesGoldenFile('goldens/glass_bar_$mode.png'),
        );
      } finally {
        debugDisableShadows = shadowsWere;
      }
    });
  }
}

class _Checkers extends StatelessWidget {
  const _Checkers();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _CheckerPainter(),
    child: const SizedBox.expand(),
  );
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter();

  static const double _cell = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = const Color(0xFF6E7BD9);
    final dark = Paint()..color = const Color(0xFF2C3566);
    for (var row = 0; row * _cell < size.height; row++) {
      for (var column = 0; column * _cell < size.width; column++) {
        canvas.drawRect(
          Rect.fromLTWH(column * _cell, row * _cell, _cell, _cell),
          (row + column).isEven ? light : dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter oldDelegate) => false;
}
