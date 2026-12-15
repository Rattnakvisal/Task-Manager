import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Core brand indigo-violet shared across WorkMind Light and Dark modes.
const brandBlue = Color(0xFF5B4DFF);
const brandPurple = Color(0xFF5B4DFF);

/// Light-mode studio canvas background preserved for backward compatibility.
const surfaceBg = Color(0xFFF3F5FA);

/// Semantic design tokens for WorkMind's Light (Porcelain Studio) and
/// Dark (Obsidian Slate) visual themes.
@immutable
class WorkMindColors extends ThemeExtension<WorkMindColors> {
  const WorkMindColors({
    required this.isDark,
    required this.bgPrimary,
    required this.bgElevated,
    required this.bgSubtle,
    required this.bgMuted,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textFaint,
    required this.brand,
    required this.brandBright,
    required this.brandForeground,
    required this.brandSoftBg,
    required this.brandSoftBorder,
    required this.successFg,
    required this.successBg,
    required this.successBorder,
    required this.warningFg,
    required this.warningBg,
    required this.warningBorder,
    required this.dangerFg,
    required this.dangerBg,
    required this.dangerBorder,
    required this.infoFg,
    required this.infoBg,
    required this.infoBorder,
    required this.violetFg,
    required this.violetBg,
    required this.violetBorder,
    required this.cardShadowColor,
    required this.shadowOpacity,
    required this.streakStart,
    required this.streakEnd,
    required this.streakBorder,
    required this.navGlassBg,
    required this.navBorder,
    required this.modalBackdrop,
    required this.inputFill,
    required this.inputBorder,
  });

  final bool isDark;
  final Color bgPrimary;
  final Color bgElevated;
  final Color bgSubtle;
  final Color bgMuted;
  final Color border;
  final Color borderStrong;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textFaint;
  final Color brand;
  final Color brandBright;
  final Color brandForeground;
  final Color brandSoftBg;
  final Color brandSoftBorder;
  final Color successFg;
  final Color successBg;
  final Color successBorder;
  final Color warningFg;
  final Color warningBg;
  final Color warningBorder;
  final Color dangerFg;
  final Color dangerBg;
  final Color dangerBorder;
  final Color infoFg;
  final Color infoBg;
  final Color infoBorder;
  final Color violetFg;
  final Color violetBg;
  final Color violetBorder;
  final Color cardShadowColor;
  final double shadowOpacity;
  final Color streakStart;
  final Color streakEnd;
  final Color streakBorder;
  final Color navGlassBg;
  final Color navBorder;
  final Color modalBackdrop;
  final Color inputFill;
  final Color inputBorder;

  static const light = WorkMindColors(
    isDark: false,
    bgPrimary: Color(0xFFF3F5FA),
    bgElevated: Color(0xFFFFFFFF),
    bgSubtle: Color(0xFFF8FAFC),
    bgMuted: Color(0xFFF1F5F9),
    border: Color(0xFFE5EAF2),
    borderStrong: Color(0xFFCBD5E1),
    divider: Color(0xFFF1F5F9),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    textFaint: Color(0xFF94A3B8),
    brand: Color(0xFF5B4DFF),
    brandBright: Color(0xFF6D5FFF),
    brandForeground: Color(0xFF5B4DFF),
    brandSoftBg: Color(0xFFEEF2FF),
    brandSoftBorder: Color(0xFFC7D2FE),
    successFg: Color(0xFF059669),
    successBg: Color(0xFFECFDF5),
    successBorder: Color(0xFFA7F3D0),
    warningFg: Color(0xFFD97706),
    warningBg: Color(0xFFFFFBEB),
    warningBorder: Color(0xFFFDE68A),
    dangerFg: Color(0xFFDC2626),
    dangerBg: Color(0xFFFEF2F2),
    dangerBorder: Color(0xFFFECACA),
    infoFg: Color(0xFF2563EB),
    infoBg: Color(0xFFEFF6FF),
    infoBorder: Color(0xFFBFDBFE),
    violetFg: Color(0xFF7C3AED),
    violetBg: Color(0xFFF5F3FF),
    violetBorder: Color(0xFFDDD6FE),
    cardShadowColor: Color(0xFF0F172A),
    shadowOpacity: 0.045,
    streakStart: Color(0xFFFFFFFF),
    streakEnd: Color(0xFFFFFBEB),
    streakBorder: Color(0xFFFDE68A),
    navGlassBg: Color(0xEBFFFFFF),
    navBorder: Color(0xFFE2E8F0),
    modalBackdrop: Color(0x570F172A),
    inputFill: Color(0xFFFFFFFF),
    inputBorder: Color(0xFFE2E8F0),
  );

  static const dark = WorkMindColors(
    isDark: true,
    bgPrimary: Color(0xFF080C16),
    bgElevated: Color(0xFF111827),
    bgSubtle: Color(0xFF172033),
    bgMuted: Color(0xFF1E293B),
    border: Color(0xFF233044),
    borderStrong: Color(0xFF334155),
    divider: Color(0xFF1E293B),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    textFaint: Color(0xFF64748B),
    brand: Color(0xFF7C6FFF),
    brandBright: Color(0xFF9489FF),
    brandForeground: Color(0xFFA5B4FC),
    brandSoftBg: Color(0x286366F1),
    brandSoftBorder: Color(0x526366F1),
    successFg: Color(0xFF34D399),
    successBg: Color(0x2410B981),
    successBorder: Color(0x4D10B981),
    warningFg: Color(0xFFFBBF24),
    warningBg: Color(0x24F59E0B),
    warningBorder: Color(0x4DF59E0B),
    dangerFg: Color(0xFFF87171),
    dangerBg: Color(0x24EF4444),
    dangerBorder: Color(0x4DEF4444),
    infoFg: Color(0xFF60A5FA),
    infoBg: Color(0x243B82F6),
    infoBorder: Color(0x4D3B82F6),
    violetFg: Color(0xFFC084FC),
    violetBg: Color(0x248B5CF6),
    violetBorder: Color(0x4D8B5CF6),
    cardShadowColor: Color(0xFF000000),
    shadowOpacity: 0.30,
    streakStart: Color(0xFF141B2D),
    streakEnd: Color(0xFF1F160E),
    streakBorder: Color(0x66F59E0B),
    navGlassBg: Color(0xEA0F172A),
    navBorder: Color(0xFF1E293B),
    modalBackdrop: Color(0x88020617),
    inputFill: Color(0xFF151E30),
    inputBorder: Color(0xFF283548),
  );

  Color get doneCardBg =>
      isDark ? const Color(0xFF151C32) : const Color(0xFFF9F8FE);
  Color get doneCardBorder =>
      isDark ? const Color(0xFF312E81) : const Color(0xFFE4DCFF);

  Color priorityFg(String value) => switch (value) {
    'high' => isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626),
    'medium' => isDark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
    _ => isDark ? const Color(0xFF6EE7B7) : const Color(0xFF059669),
  };

  Color priorityBg(String value) => switch (value) {
    'high' => isDark ? const Color(0x28EF4444) : const Color(0xFFFEE2E2),
    'medium' => isDark ? const Color(0x28F59E0B) : const Color(0xFFFEF3C7),
    _ => isDark ? const Color(0x2810B981) : const Color(0xFFD1FAE5),
  };

  Color priorityBorder(String value) => switch (value) {
    'high' => isDark ? const Color(0x55EF4444) : const Color(0xFFFCA5A5),
    'medium' => isDark ? const Color(0x55F59E0B) : const Color(0xFFFDE68A),
    _ => isDark ? const Color(0x5510B981) : const Color(0xFFA7F3D0),
  };

  Color categoryFg(String category) {
    final c = category.toLowerCase();
    if (c.contains('ui') || c.contains('ux') || c.contains('design')) {
      return violetFg;
    } else if (c.contains('dev') ||
        c.contains('code') ||
        c.contains('feature') ||
        c.contains('tech')) {
      return infoFg;
    } else if (c.contains('doc') || c.contains('write')) {
      return warningFg;
    } else if (c.contains('plan') || c.contains('strategy')) {
      return successFg;
    }
    return textMuted;
  }

  Color categoryBg(String category) {
    final c = category.toLowerCase();
    if (c.contains('ui') || c.contains('ux') || c.contains('design')) {
      return violetBg;
    } else if (c.contains('dev') ||
        c.contains('code') ||
        c.contains('feature') ||
        c.contains('tech')) {
      return infoBg;
    } else if (c.contains('doc') || c.contains('write')) {
      return warningBg;
    } else if (c.contains('plan') || c.contains('strategy')) {
      return successBg;
    }
    return bgMuted;
  }

  Color statusFg(String status) => switch (status) {
    'in_progress' => violetFg,
    'completed' => successFg,
    _ => infoFg,
  };

  Color statusBg(String status) => switch (status) {
    'in_progress' => violetBg,
    'completed' => successBg,
    _ => infoBg,
  };

  Color statusBorder(String status) => switch (status) {
    'in_progress' => violetBorder,
    'completed' => successBorder,
    _ => infoBorder,
  };

  List<BoxShadow> get softShadow => [
    BoxShadow(
      color: cardShadowColor.withValues(alpha: shadowOpacity),
      blurRadius: isDark ? 18 : 14,
      offset: const Offset(0, 4),
    ),
  ];

  BoxDecoration cardDecoration({
    Color? color,
    Color? borderColor,
    double radius = 20,
    double borderWidth = 1.2,
    bool withShadow = true,
  }) => BoxDecoration(
    color: color ?? bgElevated,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor ?? border, width: borderWidth),
    boxShadow: withShadow ? softShadow : null,
  );

  BoxDecoration subtleDecoration({
    Color? color,
    Color? borderColor,
    double radius = 16,
    double borderWidth = 1.0,
  }) => BoxDecoration(
    color: color ?? bgSubtle,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor ?? border, width: borderWidth),
  );

  @override
  WorkMindColors copyWith({
    bool? isDark,
    Color? bgPrimary,
    Color? bgElevated,
    Color? bgSubtle,
    Color? bgMuted,
    Color? border,
    Color? borderStrong,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textFaint,
    Color? brand,
    Color? brandBright,
    Color? brandForeground,
    Color? brandSoftBg,
    Color? brandSoftBorder,
    Color? successFg,
    Color? successBg,
    Color? successBorder,
    Color? warningFg,
    Color? warningBg,
    Color? warningBorder,
    Color? dangerFg,
    Color? dangerBg,
    Color? dangerBorder,
    Color? infoFg,
    Color? infoBg,
    Color? infoBorder,
    Color? violetFg,
    Color? violetBg,
    Color? violetBorder,
    Color? cardShadowColor,
    double? shadowOpacity,
    Color? streakStart,
    Color? streakEnd,
    Color? streakBorder,
    Color? navGlassBg,
    Color? navBorder,
    Color? modalBackdrop,
    Color? inputFill,
    Color? inputBorder,
  }) => WorkMindColors(
    isDark: isDark ?? this.isDark,
    bgPrimary: bgPrimary ?? this.bgPrimary,
    bgElevated: bgElevated ?? this.bgElevated,
    bgSubtle: bgSubtle ?? this.bgSubtle,
    bgMuted: bgMuted ?? this.bgMuted,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    divider: divider ?? this.divider,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    textFaint: textFaint ?? this.textFaint,
    brand: brand ?? this.brand,
    brandBright: brandBright ?? this.brandBright,
    brandForeground: brandForeground ?? this.brandForeground,
    brandSoftBg: brandSoftBg ?? this.brandSoftBg,
    brandSoftBorder: brandSoftBorder ?? this.brandSoftBorder,
    successFg: successFg ?? this.successFg,
    successBg: successBg ?? this.successBg,
    successBorder: successBorder ?? this.successBorder,
    warningFg: warningFg ?? this.warningFg,
    warningBg: warningBg ?? this.warningBg,
    warningBorder: warningBorder ?? this.warningBorder,
    dangerFg: dangerFg ?? this.dangerFg,
    dangerBg: dangerBg ?? this.dangerBg,
    dangerBorder: dangerBorder ?? this.dangerBorder,
    infoFg: infoFg ?? this.infoFg,
    infoBg: infoBg ?? this.infoBg,
    infoBorder: infoBorder ?? this.infoBorder,
    violetFg: violetFg ?? this.violetFg,
    violetBg: violetBg ?? this.violetBg,
    violetBorder: violetBorder ?? this.violetBorder,
    cardShadowColor: cardShadowColor ?? this.cardShadowColor,
    shadowOpacity: shadowOpacity ?? this.shadowOpacity,
    streakStart: streakStart ?? this.streakStart,
    streakEnd: streakEnd ?? this.streakEnd,
    streakBorder: streakBorder ?? this.streakBorder,
    navGlassBg: navGlassBg ?? this.navGlassBg,
    navBorder: navBorder ?? this.navBorder,
    modalBackdrop: modalBackdrop ?? this.modalBackdrop,
    inputFill: inputFill ?? this.inputFill,
    inputBorder: inputBorder ?? this.inputBorder,
  );

  @override
  WorkMindColors lerp(covariant ThemeExtension<WorkMindColors>? other, double t) {
    if (other is! WorkMindColors) return this;
    return WorkMindColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      bgPrimary: Color.lerp(bgPrimary, other.bgPrimary, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgSubtle: Color.lerp(bgSubtle, other.bgSubtle, t)!,
      bgMuted: Color.lerp(bgMuted, other.bgMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textFaint: Color.lerp(textFaint, other.textFaint, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandBright: Color.lerp(brandBright, other.brandBright, t)!,
      brandForeground: Color.lerp(brandForeground, other.brandForeground, t)!,
      brandSoftBg: Color.lerp(brandSoftBg, other.brandSoftBg, t)!,
      brandSoftBorder: Color.lerp(brandSoftBorder, other.brandSoftBorder, t)!,
      successFg: Color.lerp(successFg, other.successFg, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successBorder: Color.lerp(successBorder, other.successBorder, t)!,
      warningFg: Color.lerp(warningFg, other.warningFg, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      dangerFg: Color.lerp(dangerFg, other.dangerFg, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      infoFg: Color.lerp(infoFg, other.infoFg, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t)!,
      violetFg: Color.lerp(violetFg, other.violetFg, t)!,
      violetBg: Color.lerp(violetBg, other.violetBg, t)!,
      violetBorder: Color.lerp(violetBorder, other.violetBorder, t)!,
      cardShadowColor: Color.lerp(cardShadowColor, other.cardShadowColor, t)!,
      shadowOpacity: shadowOpacity + (other.shadowOpacity - shadowOpacity) * t,
      streakStart: Color.lerp(streakStart, other.streakStart, t)!,
      streakEnd: Color.lerp(streakEnd, other.streakEnd, t)!,
      streakBorder: Color.lerp(streakBorder, other.streakBorder, t)!,
      navGlassBg: Color.lerp(navGlassBg, other.navGlassBg, t)!,
      navBorder: Color.lerp(navBorder, other.navBorder, t)!,
      modalBackdrop: Color.lerp(modalBackdrop, other.modalBackdrop, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
    );
  }
}

/// Safe `BuildContext` accessors that always resolve to [WorkMindColors.light]
/// or [WorkMindColors.dark], even inside standalone widget tests.
extension WorkMindThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  WorkMindColors get wm =>
      Theme.of(this).extension<WorkMindColors>() ??
      (isDark ? WorkMindColors.dark : WorkMindColors.light);
}

/// Complete Material 3 Light & Dark `ThemeData` builders for WorkMind.
class WorkMindTheme {
  const WorkMindTheme._();

  static ThemeData light() => _buildTheme(WorkMindColors.light);
  static ThemeData dark() => _buildTheme(WorkMindColors.dark);

  static ThemeData _buildTheme(WorkMindColors wm) {
    final brightness = wm.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brandPurple,
      brightness: brightness,
      primary: wm.brand,
      onPrimary: Colors.white,
      secondary: wm.violetFg,
      surface: wm.bgElevated,
      onSurface: wm.textPrimary,
      outline: wm.borderStrong,
      outlineVariant: wm.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: wm.bgPrimary,
      canvasColor: wm.bgElevated,
      dividerColor: wm.divider,
      extensions: [wm],
      appBarTheme: AppBarTheme(
        backgroundColor: wm.bgPrimary,
        foregroundColor: wm.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: wm.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: wm.textPrimary),
        titleTextStyle: TextStyle(
          color: wm.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: wm.bgElevated,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: wm.border, width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: wm.inputFill,
        hintStyle: TextStyle(color: wm.textFaint, fontWeight: FontWeight.w500),
        labelStyle: TextStyle(color: wm.textMuted, fontWeight: FontWeight.w600),
        prefixIconColor: wm.textMuted,
        suffixIconColor: wm.textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: wm.inputBorder, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: wm.inputBorder, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: wm.brand, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: wm.dangerFg, width: 1.3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: wm.brand,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: wm.textPrimary,
          side: BorderSide(color: wm.borderStrong, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: wm.brandForeground),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: wm.bgMuted,
        selectedColor: wm.brandSoftBg,
        side: BorderSide(color: wm.border),
        labelStyle: TextStyle(
          color: wm.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        secondaryLabelStyle: TextStyle(
          color: wm.brandForeground,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: wm.divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: wm.isDark
            ? const Color(0xFF1E293B)
            : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
        actionTextColor: const Color(0xFFA5B4FC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: wm.isDark ? wm.border : Colors.transparent,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: wm.bgElevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: wm.bgElevated,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: wm.bgElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: wm.border),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: wm.bgElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: wm.border),
        ),
        textStyle: TextStyle(
          color: wm.textPrimary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(wm.bgElevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(8),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: wm.border),
            ),
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: wm.bgElevated,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: wm.brand,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: wm.border),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: wm.brand,
        linearTrackColor: wm.bgMuted,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return wm.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return wm.brand;
          return wm.bgMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return wm.brand;
          return wm.borderStrong;
        }),
      ),
    );
  }
}
