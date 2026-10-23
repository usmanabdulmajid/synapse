library;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart' show Color;

import 'paper.dart';

enum SynapsePaperTone {
  neutral('neutral', Color(0xFFF4F1EA)),

  yellow('yellow', Color(0xFFE9EFA5)),

  pink('pink', Color(0xFFF2C5D9)),

  lavender('lavender', Color(0xFFDCD0E8)),

  blue('blue', Color(0xFFBDE5EA)),

  peach('peach', Color(0xFFF5D0B9)),

  sage('sage', Color(0xFFC9DDC4)),

  mint('mint', Color(0xFFC5E5D8)),

  powder('powder', Color(0xFFCDDDF3)),

  rose('rose', Color(0xFFE7C2C0)),

  apricot('apricot', Color(0xFFF0DFB6)),

  slate('slate', Color(0xFFD7DCE3));

  const SynapsePaperTone(this.id, this.paper);

  final String id;

  final Color paper;

  static SynapsePaperTone byId(String? id) {
    for (final tone in values) {
      if (tone.id == id) return tone;
    }
    return neutral;
  }

  static const SynapsePaperTone fallback = neutral;

  static const Color _inkSeed = Color(0xFF15140F);

  static const double _inkDepth = 0.84;

  Color get ink => Color.lerp(paper, _inkSeed, _inkDepth)!;

  static const double quietInk = 0.55;

  static const double markWash = 0.14;

  static const double selectionWash = 0.22;

  static const double faintInk = 0.75;

  static const double foldBackLift = 0.08;

  static const double mutedInkDepth = 0.8;

  static const double borderDepth = 0.16;

  static const double foldCreaseOpacity = 0.18;

  static const double foldShadowOpacity = 0.08;

  Color get back => Color.lerp(paper, ink, foldBackLift)!;

  Color get mutedInk => Color.lerp(paper, ink, mutedInkDepth)!;

  Color get border => Color.lerp(paper, ink, borderDepth)!;

  Color get crease => ink.withValues(alpha: foldCreaseOpacity).over(back);

  Color get creaseShadow => ink.withValues(alpha: foldShadowOpacity).over(back);

  @override
  String toString() => 'SynapsePaperTone($id)';
}

@immutable
final class SynapsePaperPalette {
  const SynapsePaperPalette._();

  static const List<SynapsePaperTone> tones = SynapsePaperTone.values;

  static const int maximumTones = 12;
}
