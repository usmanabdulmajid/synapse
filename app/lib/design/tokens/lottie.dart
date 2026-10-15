library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'scales.dart';

@immutable
final class LottieArtwork {
  const LottieArtwork({
    required this.asset,
    required this.canvas,
    required this.visible,
    required this.sha256,
  });

  final String asset;

  final Size canvas;

  final Rect visible;

  final String sha256;

  double get scale =>
      SynapseSizing.glyphMd / math.max(visible.width, visible.height);

  Size get drawSize => Size(canvas.width * scale, canvas.height * scale);

  Offset get centring => Offset(
    (visible.center.dx - canvas.width / 2) * scale,
    (visible.center.dy - canvas.height / 2) * scale,
  );
}

abstract final class SynapseLottie {
  static const LottieArtwork trash = LottieArtwork(
    asset: 'assets/animations/trash_lottie.json',
    canvas: Size(240, 240),

    visible: Rect.fromLTWH(30, 10, 180, 210),
    sha256: '05c9619dc034c6e8fcf95a2f856b16ddd24aad055917a1066bb97791e2c3de5d',
  );

  static const LottieArtwork share = LottieArtwork(
    asset: 'assets/animations/share_lottie.json',
    canvas: Size(192, 192),

    visible: Rect.fromLTWH(42, 7, 122, 172),
    sha256: 'a2a16f36d48f049aab10e2a7b6ade4ea1a7848c204ea316a73ab6faaa83db2db',
  );

  static const List<LottieArtwork> all = [trash, share];
}
