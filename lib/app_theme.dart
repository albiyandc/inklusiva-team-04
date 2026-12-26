import 'package:flutter/material.dart';

import 'features/mitra/mitra_surface_page.dart';
import 'features/mitra/mitra_theme.dart';

const appName = 'INKLUSIVA';

// Keep existing form and account screens on the same palette as the booking flow.
abstract final class BrandColors {
  static const green = mitraTeal;
  static const greenDark = mitraTealDark;
  static const gold = mitraTeal;
  static const goldOnDark = mitraMint;
  static const goldSoft = mitraTonal;
  static const ink = mitraInk;
  static const muted = mitraMuted;
  static const cream = mitraSurface;
  static const border = Color(0xFFCFE1DC);
  static const paleGreen = mitraPanel;
  static const error = Color(0xFFBA1A1A);
}

ThemeData buildAppTheme() => mitraTheme();
