library;

class MotionStep {
  const MotionStep(this.name, this.duration);

  final String name;

  final Duration duration;
}

abstract final class SynapseMotion {
  static const Duration highlight = Duration(milliseconds: 140);

  static const Duration foldReset = Duration(milliseconds: 280);

  static const Duration actionArea = Duration(milliseconds: 240);

  static const Duration foldArm = Duration(milliseconds: 300);

  static const Duration navLabel = Duration(milliseconds: 250);

  static const Duration selection = Duration(milliseconds: 160);

  static const Duration themeChange = Duration(milliseconds: 260);

  static const List<MotionStep> steps = [
    MotionStep('highlight', highlight),
    MotionStep('foldReset', foldReset),
    MotionStep('actionArea', actionArea),
    MotionStep('foldArm', foldArm),
    MotionStep('navLabel', navLabel),
    MotionStep('selection', selection),
    MotionStep('themeChange', themeChange),
  ];
}
