import 'package:material_ui/material_ui.dart';

import '../core/models/cleanup_item.dart';

@immutable
class UnbloatColors extends ThemeExtension<UnbloatColors> {
  const UnbloatColors({
    required this.canvas,
    required this.sidebar,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.mintBg,
    required this.mintFg,
    required this.peachBg,
    required this.peachFg,
    required this.butterBg,
    required this.butterFg,
    required this.lavenderBg,
    required this.lavenderFg,
    required this.skyBg,
    required this.skyFg,
    required this.codeBg,
    required this.primaryBtnBg,
    required this.primaryBtnFg,
    required this.dialogBg,
    required this.dialogBorder,
    required this.dialogBarrier,
    required this.dialogShadow,
  });

  final Color canvas;
  final Color sidebar;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color mintBg;
  final Color mintFg;
  final Color peachBg;
  final Color peachFg;
  final Color butterBg;
  final Color butterFg;
  final Color lavenderBg;
  final Color lavenderFg;
  final Color skyBg;
  final Color skyFg;
  final Color codeBg;
  final Color primaryBtnBg;
  final Color primaryBtnFg;
  final Color dialogBg;
  final Color dialogBorder;
  final Color dialogBarrier;
  final Color dialogShadow;

  static const light = UnbloatColors(
    canvas: Color(0xFFF8F9FA),
    sidebar: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFF2F4F7),
    border: Color(0xFFE6E9EF),
    textPrimary: Color(0xFF1A1D21),
    textMuted: Color(0xFF667085),
    mintBg: Color(0xFFE8F8F0),
    mintFg: Color(0xFF1D6B46),
    peachBg: Color(0xFFFDF0EC),
    peachFg: Color(0xFFA44630),
    butterBg: Color(0xFFFFF7E0),
    butterFg: Color(0xFF85600F),
    lavenderBg: Color(0xFFF1ECFD),
    lavenderFg: Color(0xFF543DA0),
    skyBg: Color(0xFFEAF4FE),
    skyFg: Color(0xFF235D96),
    codeBg: Color(0xFFF2F4F7),
    primaryBtnBg: Color(0xFF1A1D21),
    primaryBtnFg: Color(0xFFFFFFFF),
    dialogBg: Color(0xFFFFFFFF),
    dialogBorder: Color(0xFFD0D5DD),
    dialogBarrier: Color(0x66101828),
    dialogShadow: Color(0x33101828),
  );

  static const slateDark = UnbloatColors(
    canvas: Color(0xFF141518),
    sidebar: Color(0xFF17181C),
    card: Color(0xFF1C1E22),
    cardAlt: Color(0xFF23262C),
    border: Color(0xFF2B2E35),
    textPrimary: Color(0xFFECEEF2),
    textMuted: Color(0xFF949AA6),
    mintBg: Color(0xFF1D2B24),
    mintFg: Color(0xFF8CD4B2),
    peachBg: Color(0xFF2D211E),
    peachFg: Color(0xFFE8A897),
    butterBg: Color(0xFF2A251B),
    butterFg: Color(0xFFE6CFA0),
    lavenderBg: Color(0xFF252233),
    lavenderFg: Color(0xFFBFB0EE),
    skyBg: Color(0xFF1B2630),
    skyFg: Color(0xFF96C4ED),
    codeBg: Color(0xFF111317),
    primaryBtnBg: Color(0xFF8CD4B2),
    primaryBtnFg: Color(0xFF102019),
    dialogBg: Color(0xFF23262D),
    dialogBorder: Color(0xFF3E434F),
    dialogBarrier: Color(0xBA090A0D),
    dialogShadow: Color(0xCC000000),
  );

  static const pureBlack = UnbloatColors(
    canvas: Color(0xFF000000),
    sidebar: Color(0xFF070809),
    card: Color(0xFF0E0F11),
    cardAlt: Color(0xFF16181C),
    border: Color(0xFF222429),
    textPrimary: Color(0xFFF2F4F7),
    textMuted: Color(0xFF8E95A2),
    mintBg: Color(0xFF16241D),
    mintFg: Color(0xFF8CD4B2),
    peachBg: Color(0xFF261B18),
    peachFg: Color(0xFFE8A897),
    butterBg: Color(0xFF241F15),
    butterFg: Color(0xFFE6CFA0),
    lavenderBg: Color(0xFF1D1A2B),
    lavenderFg: Color(0xFFBFB0EE),
    skyBg: Color(0xFF141F29),
    skyFg: Color(0xFF96C4ED),
    codeBg: Color(0xFF08090B),
    primaryBtnBg: Color(0xFF8CD4B2),
    primaryBtnFg: Color(0xFF0D1A14),
    dialogBg: Color(0xFF181A20),
    dialogBorder: Color(0xFF3A3F4B),
    dialogBarrier: Color(0xCC000000),
    dialogShadow: Color(0xE6000000),
  );

  @override
  UnbloatColors copyWith({Color? canvas}) => this;

  @override
  UnbloatColors lerp(ThemeExtension<UnbloatColors>? other, double t) {
    if (other is! UnbloatColors) return this;
    return UnbloatColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardAlt: Color.lerp(cardAlt, other.cardAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      mintBg: Color.lerp(mintBg, other.mintBg, t)!,
      mintFg: Color.lerp(mintFg, other.mintFg, t)!,
      peachBg: Color.lerp(peachBg, other.peachBg, t)!,
      peachFg: Color.lerp(peachFg, other.peachFg, t)!,
      butterBg: Color.lerp(butterBg, other.butterBg, t)!,
      butterFg: Color.lerp(butterFg, other.butterFg, t)!,
      lavenderBg: Color.lerp(lavenderBg, other.lavenderBg, t)!,
      lavenderFg: Color.lerp(lavenderFg, other.lavenderFg, t)!,
      skyBg: Color.lerp(skyBg, other.skyBg, t)!,
      skyFg: Color.lerp(skyFg, other.skyFg, t)!,
      codeBg: Color.lerp(codeBg, other.codeBg, t)!,
      primaryBtnBg: Color.lerp(primaryBtnBg, other.primaryBtnBg, t)!,
      primaryBtnFg: Color.lerp(primaryBtnFg, other.primaryBtnFg, t)!,
      dialogBg: Color.lerp(dialogBg, other.dialogBg, t)!,
      dialogBorder: Color.lerp(dialogBorder, other.dialogBorder, t)!,
      dialogBarrier: Color.lerp(dialogBarrier, other.dialogBarrier, t)!,
      dialogShadow: Color.lerp(dialogShadow, other.dialogShadow, t)!,
    );
  }
}

extension UnbloatThemeX on BuildContext {
  UnbloatColors get uc => Theme.of(this).extension<UnbloatColors>()!;
}

ThemeData buildUnbloatTheme(UnbloatColors colors, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final clickableCursor = WidgetStateProperty.resolveWith<MouseCursor>(
    (states) => states.contains(WidgetState.disabled)
        ? SystemMouseCursors.basic
        : SystemMouseCursors.click,
  );
  final hoverTint = colors.textPrimary.withValues(alpha: isDark ? 0.08 : 0.05);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: colors.canvas,
    hoverColor: hoverTint,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.primaryBtnBg,
      onPrimary: colors.primaryBtnFg,
      secondary: colors.lavenderFg,
      onSecondary: isDark ? Colors.black : Colors.white,
      error: colors.peachFg,
      onError: isDark ? Colors.black : Colors.white,
      surface: colors.card,
      onSurface: colors.textPrimary,
      outline: colors.border,
    ),
    dividerColor: colors.border,
    fontFamily: '.AppleSystemUIFont',
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: colors.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
      bodyMedium: TextStyle(fontSize: 13.5, color: colors.textPrimary),
      bodySmall: TextStyle(fontSize: 12, color: colors.textMuted),
    ),
    cardTheme: CardThemeData(
      color: colors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.dialogBg,
      barrierColor: colors.dialogBarrier,
      surfaceTintColor: Colors.transparent,
      elevation: 24,
      shadowColor: colors.dialogShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.dialogBorder, width: 1.2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickableCursor,
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickableCursor,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) ? hoverTint : null,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.hovered)
                ? colors.textMuted.withValues(alpha: 0.55)
                : colors.border,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickableCursor,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) ? hoverTint : null,
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickableCursor,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) ? hoverTint : null,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickableCursor,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered) ? hoverTint : null,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide(color: colors.border),
    ),
    checkboxTheme: CheckboxThemeData(
      mouseCursor: clickableCursor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    listTileTheme: ListTileThemeData(mouseCursor: clickableCursor),
    extensions: [colors],
  );
}

ThemeMode toFlutterThemeMode(ThemePreference pref) => switch (pref) {
  ThemePreference.system => ThemeMode.system,
  ThemePreference.light => ThemeMode.light,
  ThemePreference.dark => ThemeMode.dark,
};
