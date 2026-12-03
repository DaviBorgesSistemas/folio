import 'package:flutter/material.dart';

extension ScreenContext on BuildContext {
  double get width => MediaQuery.sizeOf(this).width;

  double get safeBottom => MediaQuery.paddingOf(this).bottom;

  double wp(double percent) => width * percent / 100;
}
