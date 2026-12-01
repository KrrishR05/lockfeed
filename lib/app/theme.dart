import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Extra palette values Material's ColorScheme doesn't cover.
/// Both themes share the hand-drawn "paper + ink + highlighter" identity from the icon.
@immutable
class LF extends ThemeExtension<LF> {
  const LF({
    required this.bg,
    required this.card,
    required this.border,
    required this.ink,
    required this.text,
    required this.muted,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
    required this.accentSoft,
    required this.warm,
    required this.highlighter,
  });

  /// [ink] draws outlines and the offset "hand-drawn" shadow under cards.
  final Color bg, card, border, ink, text, muted, success, successSoft, danger, dangerSoft, accentSoft, warm, highlighter;

  static const light = LF(
    bg: Color(0xFFF6F0E1),
    card: Color(0xFFFFFDF7),
    border: Color(0xFFE2D7BC),
    ink: Color(0xFF2A261F),
    text: Color(0xFF1D1B17),
    muted: Color(0xFF6B6457),
    success: Color(0xFF2F8F57),
    successSoft: Color(0xFFE2F2E6),
    danger: Color(0xFFC94040),
    dangerSoft: Color(0xFFF9E3DF),
    accentSoft: Color(0xFFFCEFC4),
    warm: Color(0xFFE0A100),
    highlighter: Color(0xFFF6C834),
  );

  /// "Night paper": warm charcoal and lamp-light yellow instead of generic navy.
  static const dark = LF(
    bg: Color(0xFF15130E),
    card: Color(0xFF211E17),
    border: Color(0xFF3A3427),
    ink: Color(0xFF0A0906),
    text: Color(0xFFF3ECD8),
    muted: Color(0xFFB0A68E),
    success: Color(0xFF6CCB8F),
    successSoft: Color(0xFF1C2A1F),
    danger: Color(0xFFF08A7E),
    dangerSoft: Color(0xFF33201C),
    accentSoft: Color(0xFF332B14),
    warm: Color(0xFFF6C834),
    highlighter: Color(0xFFF6C834),
  );

  @override
  LF copyWith() => this;

  @override
  LF lerp(ThemeExtension<LF>? other, double t) {
    if (other is! LF) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return LF(
      bg: l(bg, other.bg),
      card: l(card, other.card),
      border: l(border, other.border),
      ink: l(ink, other.ink),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      danger: l(danger, other.danger),
      dangerSoft: l(dangerSoft, other.dangerSoft),
      accentSoft: l(accentSoft, other.accentSoft),
      warm: l(warm, other.warm),
      highlighter: l(highlighter, other.highlighter),
    );
  }
}

extension LFContext on BuildContext {
  LF get lf => Theme.of(this).extension<LF>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}

/// Highlighter yellow for main buttons; ink text sits on it in both themes.
const kYellow = Color(0xFFF6C834);
const kInk = Color(0xFF1D1B17);
const kHand = 'Hand';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final lf = dark ? LF.dark : LF.light;
  // Accent for links, progress and selection: deep amber on paper, lamp yellow at night.
  final accent = dark ? kYellow : const Color(0xFF8A5A00);
  final scheme = ColorScheme.fromSeed(seedColor: kYellow, brightness: brightness).copyWith(
    primary: accent,
    onPrimary: dark ? kInk : Colors.white,
    secondary: kYellow,
    onSecondary: kInk,
    surface: lf.card,
    onSurface: lf.text,
    error: lf.danger,
    outline: lf.border,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: lf.bg,
    extensions: [lf],
    splashFactory: InkSparkle.splashFactory,
  );

  final text = base.textTheme.apply(bodyColor: lf.text, displayColor: lf.text);
  TextStyle? hand(TextStyle? s, double size) =>
      s?.copyWith(fontFamily: kHand, fontWeight: FontWeight.w400, fontSize: size, height: 1.1);

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: BorderSide(color: dark ? Colors.transparent : lf.ink, width: 2),
  );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: hand(text.headlineLarge, 40),
      headlineMedium: hand(text.headlineMedium, 34),
      headlineSmall: hand(text.headlineSmall, 28),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: lf.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: lf.text,
      titleTextStyle: TextStyle(fontFamily: kHand, fontSize: 28, color: lf.text),
      systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kYellow,
        foregroundColor: kInk,
        disabledBackgroundColor: lf.border,
        disabledForegroundColor: lf.muted,
        minimumSize: const Size.fromHeight(54),
        shape: buttonShape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: dark ? lf.border : lf.ink, width: dark ? 1.5 : 2),
        foregroundColor: lf.text,
        backgroundColor: lf.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: accent, textStyle: const TextStyle(fontWeight: FontWeight.w600)),
    ),
    cardTheme: CardThemeData(
      color: lf.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: lf.border)),
    ),
    dividerTheme: DividerThemeData(color: lf.border, space: 1, thickness: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent, linearTrackColor: lf.border),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kInk : lf.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kYellow : lf.bg),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? (dark ? kYellow : lf.ink) : lf.border,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: lf.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: dark ? const Color(0xFF3A3218) : const Color(0xFFFCEFC4),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? lf.text : lf.muted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? lf.text : lf.muted,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: kYellow,
        selectedForegroundColor: kInk,
        foregroundColor: lf.text,
        backgroundColor: lf.card,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: lf.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: lf.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: lf.border)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: dark ? kYellow : lf.ink, width: 1.8),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: lf.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: lf.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontFamily: kHand, fontSize: 28, color: lf.text),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}

final kLightTheme = buildTheme(Brightness.light);
final kDarkTheme = buildTheme(Brightness.dark);
