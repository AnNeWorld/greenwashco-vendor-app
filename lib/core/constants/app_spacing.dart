import 'package:flutter/material.dart';

/// Spacing scale — 1 unit = 4 px (matches Tailwind/design-system convention).
class AppSpacing {
  AppSpacing._();

  static const double xs2  = 2.0;
  static const double xs   = 4.0;
  static const double sm   = 8.0;
  static const double md   = 12.0;
  static const double lg   = 16.0;
  static const double xl   = 20.0;
  static const double xl2  = 24.0;
  static const double xl3  = 32.0;
  static const double xl4  = 40.0;
  static const double xl5  = 48.0;
  static const double xl6  = 64.0;

  // Common edge insets
  static const EdgeInsets screenPadding      = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets screenPaddingAll   = EdgeInsets.all(lg);
  static const EdgeInsets cardPadding        = EdgeInsets.all(md);
  static const EdgeInsets cardPaddingMd      = EdgeInsets.all(lg);
  static const EdgeInsets listItemPadding    = EdgeInsets.symmetric(horizontal: lg, vertical: md);
  static const EdgeInsets sectionPadding     = EdgeInsets.fromLTRB(lg, xl2, lg, sm);
  static const EdgeInsets bottomSheetPadding = EdgeInsets.fromLTRB(xl2, xl2, xl2, xl3);
}
