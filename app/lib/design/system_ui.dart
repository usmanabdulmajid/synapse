library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens/color_tokens.dart';

SystemUiOverlayStyle systemUiStyleForSurface(Color surface) {
  final darkSurface =
      ThemeData.estimateBrightnessForColor(surface) == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: surface,
    statusBarIconBrightness: darkSurface ? Brightness.light : Brightness.dark,

    statusBarBrightness: darkSurface ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: surface,
    systemNavigationBarIconBrightness: darkSurface
        ? Brightness.light
        : Brightness.dark,
  );
}

SystemUiOverlayStyle appSystemUiStyle(BuildContext context) =>
    systemUiStyleForSurface(context.synapseColors.canvas);

SystemUiOverlayStyle modalSheetSystemUiStyle(BuildContext context) {
  final theme = Theme.of(context);
  final sheetTheme = theme.bottomSheetTheme;
  final surface =
      sheetTheme.modalBackgroundColor ??
      sheetTheme.backgroundColor ??
      (theme.useMaterial3
          ? theme.colorScheme.surfaceContainerLow
          : theme.colorScheme.surface);
  return systemUiStyleForSurface(surface);
}

class SystemUiRegion extends StatelessWidget {
  const SystemUiRegion({required this.style, required this.child, super.key});

  final SystemUiOverlayStyle style;

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: style,
    sized: false,
    child: child,
  );
}
