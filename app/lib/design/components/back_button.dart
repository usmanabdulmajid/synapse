library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class SynapseBackButton extends StatelessWidget {
  const SynapseBackButton({
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final String tooltip;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final glyph = Directionality.of(context) == TextDirection.rtl
        ? LucideIcons.arrow_right
        : LucideIcons.arrow_left;

    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: IconButton(
        icon: Icon(glyph),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
