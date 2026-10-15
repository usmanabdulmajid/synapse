library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

class PaintedOp {
  PaintedOp({required this.path, required this.colour, required this.clips});

  final Path path;

  final int colour;

  final List<Path> clips;

  @override
  String toString() => 'PaintedOp($colour, clips=${clips.length})';
}

class RecordingCanvas implements Canvas {
  final List<PaintedOp> ops = [];

  final List<Path> _clips = [];

  List<Path> get _activeClips => List.unmodifiable(_clips);

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) {
    _clips.add(path);
  }

  @override
  void save() {}

  @override
  void restore() {
    if (_clips.isNotEmpty) _clips.removeLast();
  }

  @override
  void drawPath(Path path, Paint paint) {
    ops.add(
      PaintedOp(
        path: path,
        colour: paint.color.toARGB32(),
        clips: _activeClips,
      ),
    );
  }

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {
    ops.add(
      PaintedOp(
        path: Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy),
        colour: paint.color.toARGB32(),
        clips: _activeClips,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

List<PaintedOp> paint(PaperFold geometry, Brightness brightness) {
  final colors = brightness == Brightness.light
      ? SynapseColors.light()
      : SynapseColors.dark();
  final canvas = RecordingCanvas();
  NoteCardPaperPainter(
    geometry: geometry,
    paper: colors.surface,
    back: SynapsePaper.back(colors.surface, colors),
    crease: SynapsePaper.crease(colors.surface, colors),
    creaseShadow: SynapsePaper.creaseShadow(colors.surface, colors),
    radius: const Radius.circular(SynapseRadius.lg),
  ).paint(canvas, geometry.size);
  return canvas.ops;
}

const Size cardSize = Size(360, 80);

const double _root2 = 1.4142135623730951;

Offset diagonalFoldedCorner(double fold) =>
    Offset(cardSize.width - _root2 * fold, _root2 * fold);

void main() {
  group('the paper the painter lays down', () {
    test("is the card's own surface role, in both modes", () {
      for (final brightness in Brightness.values) {
        final colors = brightness == Brightness.light
            ? SynapseColors.light()
            : SynapseColors.dark();
        final ops = paint(
          PaperFold(size: cardSize, foldedCorner: diagonalFoldedCorner(20)),
          brightness,
        );

        expect(ops, isNotEmpty, reason: '$brightness: nothing was painted');
        expect(
          ops.first.colour,
          colors.surface.toARGB32(),
          reason: '$brightness: the sheet is not the surface role',
        );

        expect(ops.first.clips, hasLength(1));
        expect(ops.first.clips.single.getBounds(), ops.first.path.getBounds());
      }
    });

    test('lays the folded surface over the sheet, in the back role', () {
      for (final brightness in Brightness.values) {
        final colors = brightness == Brightness.light
            ? SynapseColors.light()
            : SynapseColors.dark();
        final geometry = PaperFold(
          size: cardSize,
          foldedCorner: diagonalFoldedCorner(20),
        );
        final ops = paint(geometry, brightness);

        final back = SynapsePaper.back(colors.surface, colors).toARGB32();
        final folded = ops.where((op) => op.colour == back).toList();
        expect(
          folded,
          hasLength(1),
          reason:
              '$brightness: the folded surface is not painted once, in the '
              'back role',
        );

        expect(folded.single.clips, hasLength(1));
        expect(
          folded.single.clips.single.getBounds(),
          folded.single.path.getBounds(),
        );
        expect(
          folded.single.path.getBounds().width,
          lessThan(cardSize.width / 2),
          reason: '$brightness: the folded surface is not a corner',
        );

        expect(ops.indexOf(folded.single), greaterThan(0));
      }
    });

    test('draws the crease along the boundary, in the crease role', () {
      for (final brightness in Brightness.values) {
        final colors = brightness == Brightness.light
            ? SynapseColors.light()
            : SynapseColors.dark();
        final geometry = PaperFold(
          size: cardSize,
          foldedCorner: diagonalFoldedCorner(20),
        );
        final ops = paint(geometry, brightness);

        final crease = SynapsePaper.crease(colors.surface, colors).toARGB32();
        final line = ops.where((op) => op.colour == crease).toList();
        expect(line, hasLength(1), reason: '$brightness: no crease was drawn');

        final expected = Path()
          ..moveTo(geometry.crease.from.dx, geometry.crease.from.dy)
          ..lineTo(geometry.crease.to.dx, geometry.crease.to.dy);
        expect(line.single.path.getBounds(), expected.getBounds());

        expect(ops.indexOf(line.single), ops.length - 1);
      }
    });

    test('casts the shadow onto the sheet, not onto the flap', () {
      final colors = SynapseColors.light();
      final geometry = PaperFold(
        size: cardSize,
        foldedCorner: diagonalFoldedCorner(20),
      );
      final ops = paint(geometry, Brightness.light);

      final shadow = SynapsePaper.creaseShadow(
        colors.surface,
        colors,
      ).toARGB32();
      final band = ops.where((op) => op.colour == shadow).toList();
      expect(band, hasLength(1), reason: 'the crease casts no shadow');

      expect(
        band.single.clips,
        hasLength(2),
        reason: 'the shadow is not held to both surfaces',
      );

      final bandBounds = band.single.path.getBounds();
      final along = geometry.crease.to - geometry.crease.from;
      final intoSheet = Offset(-along.dy, along.dx) / along.distance;

      final reach = SynapsePaper.creaseShadowWidth / 1.4142135623730951;

      expect(bandBounds.top, closeTo(geometry.crease.from.dy, 1e-2));
      expect(
        bandBounds.bottom,
        closeTo(geometry.crease.to.dy + reach, 1e-2),
        reason: 'the shadow did not reach into the sheet',
      );
      expect(
        bandBounds.left,
        closeTo(geometry.crease.from.dx - reach, 1e-2),
        reason: 'the shadow did not reach into the sheet',
      );

      final bodySide = geometry.sideOfCrease(const Offset(60, 40));
      final inside = geometry.crease.from + along / 2 + intoSheet * (reach / 2);
      expect(
        geometry.sideOfCrease(inside) * bodySide,
        greaterThan(0),
        reason: 'the shadow fell on the fold instead of the sheet',
      );
      expect(
        geometry.sideOfCrease(geometry.corner) * bodySide,
        lessThan(0),
        reason: 'the corner is on the body\'s side',
      );
    });
  });

  group('the fold changes what the painter draws', () {
    test('a deeper fold moves the crease and the folded surface with it', () {
      PaintedOp flapAt(double fold) =>
          paint(
            PaperFold(size: cardSize, foldedCorner: diagonalFoldedCorner(fold)),
            Brightness.light,
          ).firstWhere(
            (op) =>
                op.clips.length == 1 &&
                op.clips.single.getBounds() == op.path.getBounds() &&
                op.path.getBounds().width < cardSize.width / 2,
          );
      PaintedOp creaseAt(double fold) => paint(
        PaperFold(size: cardSize, foldedCorner: diagonalFoldedCorner(fold)),
        Brightness.light,
      ).last;

      expect(flapAt(16).path.getBounds(), isNot(flapAt(30).path.getBounds()));

      expect(
        flapAt(30).path.getBounds().left,
        lessThan(flapAt(16).path.getBounds().left),
        reason: 'the fold grew but the drawn surface did not move',
      );
      expect(
        creaseAt(30).path.getBounds().left,
        lessThan(creaseAt(16).path.getBounds().left),
        reason: 'the crease did not move with the fold',
      );

      final geometry = PaperFold(
        size: cardSize,
        foldedCorner: diagonalFoldedCorner(30),
      );
      final expected = ui.Rect.fromLTRB(
        geometry.foldedCorner.dx,
        0,
        cardSize.width,
        geometry.foldedCorner.dy,
      );

      for (final (actual, want) in [
        (flapAt(30).path.getBounds().left, expected.left),
        (flapAt(30).path.getBounds().top, expected.top),
        (flapAt(30).path.getBounds().right, expected.right),
        (flapAt(30).path.getBounds().bottom, expected.bottom),
      ]) {
        expect(actual, closeTo(want, 1e-2));
      }
    });
  });

  group('the card silhouette', () {
    test('is rounded, so the flat box corner is never filled', () {
      final geometry = PaperFold.resting(cardSize);
      final body = paint(geometry, Brightness.light).first.path;

      expect(body.contains(const Offset(1, 1)), isFalse);
      expect(body.contains(const Offset(180, 40)), isTrue);
      expect(
        body.getBounds(),
        ui.Rect.fromLTRB(0, 0, cardSize.width, cardSize.height),
        reason: 'the silhouette does not cover the card',
      );
    });
  });
}
