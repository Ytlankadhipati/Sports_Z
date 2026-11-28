import 'package:flutter/material.dart';

/// Spacing scale: 4 8 12 16 20 24 32 40 48 64
class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16; // default screen padding
  static const double xl = 20;
  static const double xxl = 24;
  static const double x3 = 32;
  static const double x4 = 40;
  static const double x5 = 48;
  static const double x6 = 64;

  static const screenPadding = EdgeInsets.symmetric(horizontal: l);
}

class AppRadius {
  AppRadius._();
  static const double small = 8;
  static const double medium = 12; // buttons, inputs
  static const double card = 16;
  static const double large = 20; // large containers, bottom sheets

  static BorderRadius get mediumAll => BorderRadius.circular(medium);
  static BorderRadius get cardAll => BorderRadius.circular(card);
  static const sheetTop =
      BorderRadius.vertical(top: Radius.circular(large));
}
