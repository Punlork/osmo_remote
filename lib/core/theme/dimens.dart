import 'package:flutter/animation.dart';

/// Spacing on a 4 px grid.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

abstract final class Radii {
  static const control = 8.0; // chips
  static const button = 12.0;
  static const card = 16.0;
  static const sheet = 20.0;
}

abstract final class Sizes {
  static const button = 56.0;
  static const sheetButton = 48.0;
  static const chip = 44.0; // glove-friendly
  static const icon = 18.0; // one icon size everywhere
  static const focusRing = 2.0;
  static const dot = 8.0;
  static const recordKey = 280.0;
  static const ring = 16.0; // machined ring around the lens
  static const well = 8.0; // dark gap between ring and lens
}

abstract final class Motion {
  static const ease = Cubic(0.22, 1, 0.36, 1);
  static const press = Duration(milliseconds: 120);
  static const state = Duration(milliseconds: 160);
  static const lens = Duration(milliseconds: 180);
  static const pressScale = 0.97;
}
