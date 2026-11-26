import 'package:material_ui/material_ui.dart';

const navy = Color(0xFF15394B);
const sea = Color(0xFF286775);
const mist = Color(0xFFE6F2F4);
const inkMuted = Color(0xFF516875);
const line = Color(0xFFD5E0E3);
const canvas = Color(0xFFF7F9F9);

// Hassan Allam Properties brand — from "HAP Mini Brand Book".
// Primary: Navy, White, Warm Grey. Secondary accents (use sparingly):
// Pear, Melon, Violet.
const hapNavy = Color(0xFF031B3F); // Primary — Navy #031B3F
const hapWhite = Color(0xFFFFFFFF); // Primary — White #FFFFFF
const hapWarmGrey = Color(0xFFBA9A7F); // Primary — Warm Grey #BA9A7F
const hapPear = Color(0xFFB7B72E); // Secondary — Pear #B7B72E
const hapMelon = Color(0xFFF66345); // Secondary — Melon
const hapViolet = Color(0xFF7363FF); // Secondary — Violet

// UI tints derived from the primary palette.
const hapWarmTint = Color(0xFFF5F0EB); // light Warm Grey
const hapInk = Color(0xFF55627A); // muted Navy for secondary text
const hapLine = Color(0xFFE4DCD3); // Warm Grey hairline
const hapCanvas = Color(0xFFFAF8F6); // warm off-white page background

// Typography: Aboreto (headlines), Hanken Grotesk (body),
// Mona Sans (numbers, hotlines, URLs).
const hapHeadlineFont = 'Aboreto';
const hapFont = 'HankenGrotesk';
const hapNumberFont = 'MonaSans';

TextStyle heading(double size) => TextStyle(
  fontFamily: 'serif',
  fontSize: size,
  height: 1.12,
  fontWeight: FontWeight.w400,
  letterSpacing: -0.7,
  color: navy,
);

ThemeData portalTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: line),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: navy)
        .copyWith(primary: navy, secondary: sea, surface: Colors.white),
    scaffoldBackgroundColor: canvas,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: sea, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      prefixIconColor: inkMuted,
      suffixIconColor: inkMuted,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
