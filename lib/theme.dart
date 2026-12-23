import 'package:flutter/material.dart';

const kBg = Color(0xFF0A0A0C);
const kCard = Color(0xFF15151C);
const kField = Color(0xFF1C1C25);
const kGold = Color(0xFFD4AF37);
const kGoldLight = Color(0xFFF7E08A);
const kGoldDark = Color(0xFF9C7A1E);
const kWhatsapp = Color(0xFF25D366);
const kDanger = Color(0xFFFF5A5A);

const goldGradient = LinearGradient(
  colors: [kGoldLight, kGold, kGoldDark],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: kBg,
    colorScheme: base.colorScheme.copyWith(
      primary: kGold,
      secondary: kGoldLight,
      surface: kCard,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kBg,
      foregroundColor: kGoldLight,
      elevation: 0,
      centerTitle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kField,
      labelStyle: const TextStyle(color: Colors.white70),
      hintStyle: const TextStyle(color: Colors.white38),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2E2E3A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2E2E3A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kGold, width: 1.4),
      ),
    ),
    textTheme: base.textTheme.apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
    ),
  );
}

BoxDecoration goldBorderBox({double radius = 18}) => BoxDecoration(
      color: kCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: kGold.withOpacity(0.30)),
      boxShadow: const [
        BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4)),
      ],
    );
