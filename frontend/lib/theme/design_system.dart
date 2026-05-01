// lib/theme/design_system.dart
// ==============================
// Single source of truth for all visual tokens.
// Deep space dark theme with aurora gradient accents.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─── Core palette ──────────────────────────────────────────────────────────────
const kBg          = Color(0xFF08080F);   // near-black void
const kBgCard      = Color(0xFF0F0F1E);   // elevated surface
const kBgGlass     = Color(0xFF13132A);   // glass panel
const kBorder      = Color(0xFF1E1E3A);   // subtle border

// Aurora gradient stops
const kPurple      = Color(0xFF7B2FBE);
const kViolet      = Color(0xFF9B59F5);
const kPink        = Color(0xFFE040C8);
const kCoral       = Color(0xFFFF6B6B);
const kOrange      = Color(0xFFFF9A3C);
const kCyan        = Color(0xFF00D4FF);

// Text
const kTextHigh    = Color(0xFFF0F0FF);
const kTextMid     = Color(0xFF8888AA);
const kTextLow     = Color(0xFF44445A);

// ─── Gradients ─────────────────────────────────────────────────────────────────
const kAuroraGrad = LinearGradient(
  colors: [kPurple, kPink, kCoral, kOrange],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const kCardGrad = LinearGradient(
  colors: [Color(0xFF14143A), Color(0xFF0D0D20)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const kGlassGrad = LinearGradient(
  colors: [Color(0x1AFFFFFF), Color(0x05FFFFFF)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// ─── Shadows ────────────────────────────────────────────────────────────────────
List<BoxShadow> kGlowShadow(Color color, {double blur = 24, double opacity = .35}) => [
  BoxShadow(color: color.withOpacity(opacity), blurRadius: blur, offset: const Offset(0, 8)),
  BoxShadow(color: color.withOpacity(opacity * .4), blurRadius: blur * 2),
];

List<BoxShadow> get kCardShadow => [
  BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 32, offset: const Offset(0, 12)),
  BoxShadow(color: kPurple.withOpacity(.08), blurRadius: 48),
];

// ─── Border radius ──────────────────────────────────────────────────────────────
const kRadiusSm  = BorderRadius.all(Radius.circular(12));
const kRadiusMd  = BorderRadius.all(Radius.circular(18));
const kRadiusLg  = BorderRadius.all(Radius.circular(24));
const kRadiusXl  = BorderRadius.all(Radius.circular(32));

// ─── Typography ─────────────────────────────────────────────────────────────────
TextStyle kDisplayStyle({double size = 28, FontWeight weight = FontWeight.w800}) =>
    GoogleFonts.spaceGrotesk(
      fontSize: size, fontWeight: weight, color: kTextHigh,
      letterSpacing: -1.2, height: 1.1,
    );

TextStyle kHeadStyle({double size = 18, FontWeight weight = FontWeight.w700}) =>
    GoogleFonts.spaceGrotesk(
      fontSize: size, fontWeight: weight, color: kTextHigh, letterSpacing: -.5,
    );

TextStyle kBodyStyle({double size = 14, Color? color}) =>
    GoogleFonts.inter(
      fontSize: size, color: color ?? kTextMid, height: 1.6,
    );

TextStyle kLabelStyle({double size = 11, Color? color}) =>
    GoogleFonts.inter(
      fontSize: size, color: color ?? kTextLow,
      fontWeight: FontWeight.w600, letterSpacing: .8,
    );

// ─── Global theme ────────────────────────────────────────────────────────────────
ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: kBg,
  colorScheme: const ColorScheme.dark(
    primary: kViolet, secondary: kPink,
    surface: kBgCard, onSurface: kTextHigh,
  ),
  textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: kViolet, foregroundColor: Colors.white,
      elevation: 0, shape: const RoundedRectangleBorder(borderRadius: kRadiusMd),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      textStyle: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  ),
);