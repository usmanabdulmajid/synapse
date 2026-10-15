library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:synapse_app/design/design.dart';

import '../support/golden_support.dart';

const int visibleAlpha = 16;

final class Frame {
  const Frame(this.bytes, this.width, this.height);

  final Uint8List bytes;

  final int width;

  final int height;

  (int, int, int) at(int x, int y) {
    final index = (y * width + x) * 4;
    return (bytes[index], bytes[index + 1], bytes[index + 2]);
  }

  int alphaAt(int x, int y) => bytes[(y * width + x) * 4 + 3];
}

Future<Frame> rasterise(WidgetTester tester, Key key) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  late Frame frame;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    frame = Frame(
      Uint8List.fromList(
        data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      ),
      image.width,
      image.height,
    );
    image.dispose();
  });
  return frame;
}

Rect? alphaBounds(Frame frame, {int threshold = visibleAlpha}) {
  var minX = frame.width, minY = frame.height, maxX = -1, maxY = -1;
  for (var y = 0; y < frame.height; y++) {
    for (var x = 0; x < frame.width; x++) {
      if (frame.alphaAt(x, y) < threshold) continue;
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < minX) return null;
  return Rect.fromLTRB(
    minX.toDouble(),
    minY.toDouble(),
    maxX.toDouble(),
    maxY.toDouble(),
  );
}

LottieComposition decode(LottieArtwork artwork) =>
    LottieComposition.parseJsonBytes(File(artwork.asset).readAsBytesSync());

Widget hosted(Key key, Widget child) => MaterialApp(
  theme: SynapseTheme.light,
  home: Material(
    type: MaterialType.transparency,
    child: Center(
      child: RepaintBoundary(key: key, child: child),
    ),
  ),
);

void main() {
  setUpAll(loadTestFonts);

  group('the supplied files', () {
    test('are the bytes the token file records, unmodified', () {
      for (final artwork in SynapseLottie.all) {
        final bytes = File(artwork.asset).readAsBytesSync();
        expect(
          sha256.convert(bytes).toString(),
          artwork.sha256,
          reason:
              '${artwork.asset} is not the file the ticket supplied, so '
              'every measurement below is about a different drawing',
        );
      }
    });

    test('decode to the canvas, origin and length the ticket measured', () {
      final trash = decode(SynapseLottie.trash);
      expect(
        Size(trash.bounds.width.toDouble(), trash.bounds.height.toDouble()),
        SynapseLottie.trash.canvas,
      );
      expect(trash.startFrame, 0);
      expect(trash.frameRate, 60);
      expect(trash.duration, const Duration(milliseconds: 1000));

      final share = decode(SynapseLottie.share);
      expect(
        Size(share.bounds.width.toDouble(), share.bounds.height.toDouble()),
        SynapseLottie.share.canvas,
      );
      expect(share.startFrame, 0);
      expect(share.frameRate, 60);
      expect(share.duration, const Duration(milliseconds: 1350));
    });

    test('carry different padding, so one shared scale cannot be right', () {
      double errorUnder(double shared, LottieArtwork other) =>
          (other.visible.longestSide * shared - SynapseSizing.glyphMd).abs() /
          SynapseSizing.glyphMd;

      expect(
        errorUnder(SynapseLottie.trash.scale, SynapseLottie.share),
        greaterThan(0.15),
        reason:
            'a single scale would now be right for both, which is not the case '
            'the per-asset scale was measured for',
      );
      expect(
        errorUnder(SynapseLottie.share.scale, SynapseLottie.trash),
        greaterThan(0.15),
      );
    });
  });

  group('the visible box, re-measured from the composition', () {
    for (final artwork in SynapseLottie.all) {
      testWidgets('${artwork.asset} settles on its declared box', (
        tester,
      ) async {
        final composition = decode(artwork);
        final controller = AnimationController(
          vsync: tester,
          duration: composition.duration,
        );
        final key = GlobalKey();
        final width = composition.bounds.width.toDouble();
        final height = composition.bounds.height.toDouble();
        await tester.pumpWidget(
          hosted(
            key,
            SizedBox(
              width: width,
              height: height,
              child: Lottie(
                composition: composition,
                controller: controller,
                addRepaintBoundary: false,
              ),
            ),
          ),
        );

        controller.value = 1;
        await tester.pump();
        final frame = await rasterise(tester, key);
        final measured = alphaBounds(frame);
        controller.dispose();

        expect(measured, isNotNull);

        expect(measured!.left, closeTo(artwork.visible.left, 1));
        expect(measured.top, closeTo(artwork.visible.top, 1));
        expect(measured.width, closeTo(artwork.visible.width - 1, 2));
        expect(measured.height, closeTo(artwork.visible.height - 1, 2));

        expect(
          (artwork.visible.center - Offset(width / 2, height / 2)).distance,
          greaterThan(1),
        );
      });
    }
  });

  group('the derived scale', () {
    for (final artwork in SynapseLottie.all) {
      test('${artwork.asset} inscribes the visible artwork in glyphMd', () {
        expect(
          artwork.visible.longestSide * artwork.scale,
          SynapseSizing.glyphMd,
        );
        expect(artwork.drawSize.width, lessThan(SynapseSizing.controlLg));
        expect(artwork.drawSize.height, lessThan(SynapseSizing.controlLg));
      });
    }
  });

  group('the drawing in the real target', () {
    for (final action in NoteCardAction.values) {
      testWidgets('${action.name} draws at the glyph size, inside the circle', (
        tester,
      ) async {
        const diameter = SynapseSizing.controlLg;
        final key = GlobalKey();
        await tester.pumpWidget(
          hosted(
            key,
            NoteCardActionTarget(
              key: noteCardActionKey(action),
              action: action,
              active: true,
              diameter: diameter,
            ),
          ),
        );

        await tester.pump();
        await tester.pump(SynapseMotion.highlight);
        final playback =
            tester
                    .widget<Lottie>(
                      find.descendant(
                        of: find.byKey(noteCardActionKey(action)),
                        matching: find.byType(Lottie),
                      ),
                    )
                    .controller!
                as AnimationController;
        playback.value = 1;
        await tester.pump();

        final frame = await rasterise(tester, key);
        final boundary = tester.getRect(find.byKey(key));
        final circle = tester.getRect(
          find.descendant(
            of: find.byKey(noteCardActionKey(action)),
            matching: find.byType(AnimatedContainer),
          ),
        );

        expect(circle.size, const Size(diameter, diameter));
        final drawn = tester.getSize(
          find.descendant(
            of: find.byKey(noteCardActionKey(action)),
            matching: find.byType(Lottie),
          ),
        );
        expect(drawn.width, closeTo(action.artwork.drawSize.width, 0.5));
        expect(drawn.height, closeTo(action.artwork.drawSize.height, 0.5));
        final ink = inkBounds(
          frame,
          fill: SynapseColors.light().resolve(action.fill),
          origin: circle.topLeft - boundary.topLeft,
          diameter: diameter,
        );

        // ignore: avoid_print
        expect(ink, isNotNull, reason: 'nothing was drawn in the circle');

        expect(ink!.longestSide, closeTo(SynapseSizing.glyphMd, 1));

        final centre = ink.center;
        expect(
          (centre - circle.size.center(Offset.zero)).distance,
          lessThan(1),
        );

        expect(ink.left, greaterThanOrEqualTo(0));
        expect(ink.top, greaterThanOrEqualTo(0));
        expect(ink.right, lessThanOrEqualTo(diameter));
        expect(ink.bottom, lessThanOrEqualTo(diameter));
      });
    }
  });
}

Rect? inkBounds(
  Frame frame, {
  required Color fill,
  required Offset origin,
  required double diameter,
  int inset = 2,
}) {
  var minX = frame.width, minY = frame.height, maxX = -1, maxY = -1;
  final left = origin.dx.round() + inset;
  final top = origin.dy.round() + inset;
  final right = (origin.dx + diameter).round() - inset;
  final bottom = (origin.dy + diameter).round() - inset;
  for (var y = 0; y < frame.height; y++) {
    for (var x = 0; x < frame.width; x++) {
      if (frame.alphaAt(x, y) != 255) continue;
      final (red, green, blue) = frame.at(x, y);
      final distance =
          (red - (fill.r * 255).round()).abs() +
          (green - (fill.g * 255).round()).abs() +
          (blue - (fill.b * 255).round()).abs();
      if (distance < 40) continue;
      if (x < left || x > right || y < top || y > bottom) continue;
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < minX) return null;
  return Rect.fromLTRB(
    (minX - origin.dx).toDouble(),
    (minY - origin.dy).toDouble(),
    (maxX - origin.dx).toDouble() + 1,
    (maxY - origin.dy).toDouble() + 1,
  );
}
