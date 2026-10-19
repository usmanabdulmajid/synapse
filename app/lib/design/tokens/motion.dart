library;

import 'package:flutter/animation.dart';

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

  static const Duration listRemoval = Duration(milliseconds: 220);

  static const Curve listDeparture = _QuadraticDeparture();

  static const Duration navLabel = Duration(milliseconds: 250);

  static const List<MotionStep> steps = [
    MotionStep('highlight', highlight),
    MotionStep('foldReset', foldReset),
    MotionStep('actionArea', actionArea),
    MotionStep('foldArm', foldArm),
    MotionStep('listRemoval', listRemoval),
    MotionStep('navLabel', navLabel),
  ];
}

final class _QuadraticDeparture extends Curve {
  const _QuadraticDeparture();

  @override
  double transformInternal(double t) => t * t;
}
