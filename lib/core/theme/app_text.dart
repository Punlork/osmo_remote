import 'package:flutter/material.dart';

/// Text styles without colour; add colour at the call site with `.copyWith(color: ...)`.
abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static const brand = TextStyle(fontSize: 17, fontWeight: FontWeight.w500);
  static const sheetTitle = TextStyle(fontSize: 17, fontWeight: FontWeight.w500);
  static const button = TextStyle(fontSize: 16, fontWeight: FontWeight.w500);
  static const buttonSecondary = TextStyle(fontSize: 15, fontWeight: FontWeight.w500);
  static const body = TextStyle(fontSize: 14);
  static const chip = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);
  static const label = TextStyle(fontSize: 13);
  static const figure = TextStyle(fontSize: 24, fontWeight: FontWeight.w500, fontFeatures: _tabular);
  static const keyIdle = TextStyle(fontSize: 28, fontWeight: FontWeight.w500, fontFeatures: _tabular);
  static const keyTimer = TextStyle(fontSize: 44, fontWeight: FontWeight.w500, fontFeatures: _tabular);
}
