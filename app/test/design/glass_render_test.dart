library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

const _surface = Size(390, 300);

const _items = [
  GlassNavItem(icon: LucideIcons.file_text, label: 'Notes'),
  GlassNavItem(icon: LucideIcons.messages_square, label: 'Ask'),
  GlassNavItem(icon: LucideIcons.settings, label: 'Settings'),
];

class _Frame {
  const _Frame(this.pixels, this.width, this.height, this.pixelRatio);

  final Uint8List pixels;
  final int width;
  final int height;
  final double pixelRatio;

  int blueAt(double x, double y) {
    final px = (x * pixelRatio).round().clamp(0, width - 1);
    final py = (y * pixelRatio).round().clamp(0, height - 1);
    return pixels[(py * width + px) * 4 + 2];
  }

  double meanAt(double x, double y) {
    final px = (x * pixelRatio).round().clamp(0, width - 1);
    final py = (y * pixelRatio).round().clamp(0, height - 1);
    final i = (py * width + px) * 4;
    return (pixels[i] + pixels[i + 1] + pixels[i + 2]) / 3;
  }
}

double _edgeEnergy(_Frame frame, Rect rect) {
  final y0 = (rect.top * frame.pixelRatio).round();
  final y1 = (rect.bottom * frame.pixelRatio).round();
  final x0 = (rect.left * frame.pixelRatio).round();
  final x1 = (rect.right * frame.pixelRatio).round();
  var total = 0;
  var count = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final i = (y * frame.width + x) * 4;
      final next = i + 4;
      total += (frame.pixels[i + 2] - frame.pixels[next + 2]).abs();
      count++;
    }
  }
  return count == 0 ? 0 : total / count;
}

double _meanLevel(_Frame frame, Rect rect) {
  final y0 = (rect.top * frame.pixelRatio).round();
  final y1 = (rect.bottom * frame.pixelRatio).round();
  final x0 = (rect.left * frame.pixelRatio).round();
  final x1 = (rect.right * frame.pixelRatio).round();
  var total = 0;
  var count = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      total += frame.pixels[(y * frame.width + x) * 4 + 2];
      count++;
    }
  }
  return count == 0 ? 0 : total / count;
}

Future<({_Frame frame, Rect pill})> _shoot(
  WidgetTester tester, {
  required Widget body,
  required bool withBar,
}) async {
  await tester.binding.setSurfaceSize(_surface);

  final shadowsWere = debugDisableShadows;
  debugDisableShadows = false;
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: SynapseTheme.light,
      home: RepaintBoundary(
        key: key,
        child: Scaffold(
          extendBody: withBar,
          body: body,
          bottomNavigationBar: withBar
              ? GlassNavBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelect: (_) {},
                  onAddNote: () {},
                )
              : null,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final pill = withBar
      ? tester.getRect(find.byKey(navDestinationsKey))
      : const Rect.fromLTRB(12, 224, 276, 288);
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image =
      await tester.runAsync(() => boundary.toImage(pixelRatio: 2)) as ui.Image;
  final data = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  debugDisableShadows = shadowsWere;
  return (
    frame: _Frame(data!.buffer.asUint8List(), image.width, image.height, 2),
    pill: pill,
  );
}

Rect _quietBand(Rect pill) => Rect.fromLTRB(
  pill.left + 30,
  pill.bottom - 10,
  pill.right - 30,
  pill.bottom - 4,
);

class _Stripes extends StatelessWidget {
  const _Stripes();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _StripePainter(),
    child: const SizedBox.expand(),
  );
}

class _StripePainter extends CustomPainter {
  const _StripePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var x = 0.0; x < size.width; x += 12) {
      paint.color = (x ~/ 12).isEven
          ? const Color(0xFF000000)
          : const Color(0xFFFFFFFF);
      canvas.drawRect(Rect.fromLTWH(x, 0, 12, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void main() {
  testWidgets('the backdrop is blurred through the pill', (tester) async {
    final bare = await _shoot(tester, body: const _Stripes(), withBar: false);
    final glass = await _shoot(tester, body: const _Stripes(), withBar: true);
    final band = _quietBand(glass.pill);

    final without = _edgeEnergy(bare.frame, band);
    final through = _edgeEnergy(glass.frame, band);
    // ignore: avoid_print
    print(
      'stripe edge energy: bare ${without.toStringAsFixed(2)}, '
      'through glass ${through.toStringAsFixed(2)}',
    );

    expect(
      through,
      lessThan(without * 0.35),
      reason: 'the glass did not blur the stripes under it',
    );
  });

  testWidgets('the fill lifts a dark backdrop', (tester) async {
    const body = SizedBox.expand(child: ColoredBox(color: Color(0xFF4A5568)));
    final bare = await _shoot(tester, body: body, withBar: false);
    final glass = await _shoot(tester, body: body, withBar: true);
    final band = _quietBand(glass.pill);

    final without = _meanLevel(bare.frame, band);
    final through = _meanLevel(glass.frame, band);
    // ignore: avoid_print
    print(
      'dark backdrop level: bare ${without.toStringAsFixed(1)}, '
      'through glass ${through.toStringAsFixed(1)}',
    );

    expect(
      through,
      greaterThan(without + 40),
      reason: 'the fill is too transparent to read as a surface',
    );

    expect(through, lessThan(255 - 10));
  });

  testWidgets('the top edge is lit and the pane casts a short shadow', (
    tester,
  ) async {
    const body = SizedBox.expand(child: ColoredBox(color: Color(0xFFF6F3ED)));
    final bare = await _shoot(tester, body: body, withBar: false);
    final glass = await _shoot(tester, body: body, withBar: true);
    final pill = glass.pill;

    final edge = Rect.fromLTRB(
      pill.left + 60,
      pill.top,
      pill.right - 60,
      pill.top + 1,
    );
    final inside = Rect.fromLTRB(
      pill.left + 60,
      pill.top + 5,
      pill.right - 60,
      pill.top + 6,
    );
    final edgeLevel = _meanLevel(glass.frame, edge);
    final insideLevel = _meanLevel(glass.frame, inside);
    // ignore: avoid_print
    print(
      'top edge: rim ${edgeLevel.toStringAsFixed(1)}, '
      'inside ${insideLevel.toStringAsFixed(1)}, '
      'bare ${_meanLevel(bare.frame, inside).toStringAsFixed(1)}',
    );
    expect(
      edgeLevel,
      greaterThan(insideLevel + 2),
      reason: 'the top edge is not lit: the highlight is missing or dark',
    );

    final shadow = Rect.fromLTRB(
      pill.left + 60,
      pill.bottom + 3,
      pill.right - 60,
      pill.bottom + 8,
    );
    final without = _meanLevel(bare.frame, shadow);
    final with_ = _meanLevel(glass.frame, shadow);
    // ignore: avoid_print
    print(
      'shadow band: bare ${without.toStringAsFixed(1)}, '
      'with glass ${with_.toStringAsFixed(1)}',
    );
    expect(
      with_,
      lessThan(without - 1),
      reason: 'the pane casts no shadow, so it does not sit above the page',
    );

    expect(
      without - with_,
      lessThan(12),
      reason: 'the shadow is heavy enough to lift the bar like a card',
    );
  });
}
