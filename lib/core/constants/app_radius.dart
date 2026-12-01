import 'package:flutter/material.dart';

/// Border-radius tokens — base: 8 px (matches design system `--radius: 0.5rem`).
class AppRadius {
  AppRadius._();

  static const double xs  = 4.0;
  static const double sm  = 8.0;   // base
  static const double md  = 10.0;
  static const double lg  = 12.0;
  static const double xl  = 14.0;
  static const double xl2 = 16.0;
  static const double xl3 = 20.0;
  static const double xl4 = 24.0;
  static const double xl5 = 32.0;
  static const double full = 999.0; // pill / circle

  // BorderRadius helpers
  static BorderRadius get xsBr  => BorderRadius.circular(xs);
  static BorderRadius get smBr  => BorderRadius.circular(sm);
  static BorderRadius get mdBr  => BorderRadius.circular(md);
  static BorderRadius get lgBr  => BorderRadius.circular(lg);
  static BorderRadius get xlBr  => BorderRadius.circular(xl);
  static BorderRadius get xl2Br => BorderRadius.circular(xl2);
  static BorderRadius get xl3Br => BorderRadius.circular(xl3);
  static BorderRadius get xl4Br => BorderRadius.circular(xl4);
  static BorderRadius get xl5Br => BorderRadius.circular(xl5);
  static BorderRadius get fullBr => BorderRadius.circular(full);

  static const BorderRadius topSheet = BorderRadius.vertical(top: Radius.circular(xl5));
}
