library;

import 'dart:ui' show Brightness, Color;

abstract final class SynapseInk {
  static Color foreground(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF000000);
}
