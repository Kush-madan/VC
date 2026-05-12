import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central design system — "Volunteer Connect" light palette matching the Claude design.
class AppTheme {
  AppTheme._();

  // ── Indigo/Blue-purple palette (matches design exactly) ───────────────────
  static const Color blue900 = Color(0xFF2B3A8C);
  static const Color blue800 = Color(0xFF3349A8);
  static const Color blue700 = Color(0xFF5B5EFF); // primary — indigo from design
  static const Color blue600 = Color(0xFF6B6FF5);
  static const Color blue500 = Color(0xFF8B8FFF);
  static const Color blue400 = Color(0xFFABAEFF);
  static const Color blue300 = Color(0xFFC5C7FF);
  static const Color blue200 = Color(0xFFDEDFFF);
  static const Color blue100 = Color(0xFFEEEEFF);
  static const Color blue50  = Color(0xFFF5F5FF);

  // ── Colour palette ─────────────────────────────────────────────────────────
  static const Color primary          = blue700;   // #5B5EFF
  static const Color primaryLight     = blue500;   // #8B8FFF
  static const Color primaryDark      = blue900;   // #2B3A8C
  static const Color primaryContainer = blue100;   // #EEEEFF

  static const Color accent      = Color(0xFFF59E0B); // amber — rewards
  static const Color accentDark  = Color(0xFFD97706);
  static const Color accentLight = Color(0xFFFDE68A);

  static const Color rose      = Color(0xFFEC4899); // pink — CTA punch
  static const Color roseDark  = Color(0xFFBE185D);
  static const Color roseLight = Color(0xFFFBCFE8);

  static const Color success      = Color(0xFF4CAF50);  // green — matches design
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color error        = Color(0xFFEF4444);
  static const Color warning      = Color(0xFFF59E0B);
  static const Color info         = Color(0xFF3B82F6);

  // ── Light theme neutral system ─────────────────────────────────────────────
  static const Color ink          = Color(0xFF1A1A2E);
  static const Color surface      = Color(0xFFF8F9FF);   // scaffold background — near white
  static const Color surfaceDark  = Color(0xFFEEEEFF);   // slightly tinted card
  static const Color cardBg       = Color(0xFFFFFFFF);   // pure white card
  static const Color divider      = Color(0xFFEEEEF5);   // subtle border
  static const Color textPrimary  = Color(0xFF1A1A2E);   // near black
  static const Color textSecondary = Color(0xFF666680);  // medium grey
  static const Color textHint     = Color(0xFF9999AA);   // muted

  // ── Gradients ──────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [blue700, blue500],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [blue900, blue700, blue500],
    begin: Alignment.topCenter, end: Alignment.bottomCenter,
  );

  static const LinearGradient blobGradient = LinearGradient(
    colors: [Color(0xFF5570E8), Color(0xFF6E87F0), Color(0xFF8FA3F5)],
    stops: [0, 0.55, 1],
    begin: Alignment(-0.64, -0.77),
    end: Alignment(0.64, 0.77),
  );

  static const LinearGradient roseGradient = LinearGradient(
    colors: [Color(0xFFEC4899), Color(0xFFF97316)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
    begin: Alignment.topLeft, end: Alignment.bottomRight,
  );

  // ── Rank system ────────────────────────────────────────────────────────────
  static const Map<String, Color> rankColors = {
    'Newcomer': Color(0xFF94A3B8),
    'Helper': Color(0xFF78716C),
    'Contributor': Color(0xFF3D5BD9),
    'Leader': Color(0xFFF59E0B),
    'Champion': Color(0xFFEC4899),
    'Legend': Color(0xFF2B3A8C),
  };

  static const Map<String, List<Color>> rankGradients = {
    'Newcomer':    [Color(0xFF64748B), Color(0xFF94A3B8)],
    'Helper':      [Color(0xFF57534E), Color(0xFF78716C)],
    'Contributor': [Color(0xFF3D5BD9), Color(0xFF6E87F0)],
    'Leader':      [Color(0xFFD97706), Color(0xFFF59E0B)],
    'Champion':    [Color(0xFFBE185D), Color(0xFFEC4899)],
    'Legend':      [Color(0xFF2B3A8C), Color(0xFF3D5BD9)],
  };

  static Color rankColor(String rank) =>
      rankColors[rank] ?? const Color(0xFF94A3B8);

  // ── Category system ────────────────────────────────────────────────────────
  static const Map<String, Color> categoryColors = {
    'Food & Hunger':     Color(0xFFEA580C),
    'Environment':       Color(0xFF10B981),
    'Education':         Color(0xFF3D5BD9),
    'Elderly Care':      Color(0xFFDB2777),
    'Animal Welfare':    Color(0xFF92400E),
    'Health & Wellness': Color(0xFF0D9488),
    'Emergency Aid':     Color(0xFFDC2626),
    'Arts & Culture':    Color(0xFF8B5CF6),
    'Community Support': Color(0xFF3D5BD9),
  };

  static const Map<String, List<Color>> categoryGradients = {
    'Food & Hunger':     [Color(0xFFEA580C), Color(0xFFFB923C)],
    'Environment':       [Color(0xFF10B981), Color(0xFF34D399)],
    'Education':         [Color(0xFF3D5BD9), Color(0xFF6E87F0)],
    'Elderly Care':      [Color(0xFFDB2777), Color(0xFFF472B6)],
    'Animal Welfare':    [Color(0xFF92400E), Color(0xFFD97706)],
    'Health & Wellness': [Color(0xFF0D9488), Color(0xFF2DD4BF)],
    'Emergency Aid':     [Color(0xFFDC2626), Color(0xFFF87171)],
    'Arts & Culture':    [Color(0xFF8B5CF6), Color(0xFFA78BFA)],
    'Community Support': [Color(0xFF3D5BD9), Color(0xFF6E87F0)],
  };

  static Color categoryColor(String cat) =>
      categoryColors[cat] ?? primary;

  static List<Color> categoryGrad(String cat) =>
      categoryGradients[cat] ?? [primary, primaryLight];

  static const Map<String, String> categoryEmojis = {
    'All': '', 'Food & Hunger': '', 'Environment': '',
    'Education': '', 'Elderly Care': '', 'Animal Welfare': '',
    'Health & Wellness': '', 'Emergency Aid': '',
    'Arts & Culture': '', 'Community Support': '',
  };

  static String categoryEmoji(String cat) => categoryEmojis[cat] ?? '';

  static const Map<String, Color> difficultyColors = {
    'Beginner':     Color(0xFF10B981),
    'Intermediate': Color(0xFFF59E0B),
    'Advanced':     Color(0xFFEF4444),
  };

  static Color difficultyColor(String d) =>
      difficultyColors[d] ?? const Color(0xFF10B981);

  // ── Badge tier colours ─────────────────────────────────────────────────────
  static const Map<String, List<Color>> badgeTierGradients = {
    'bronze':    [Color(0xFF92400E), Color(0xFFD97706)],
    'silver':    [Color(0xFF475569), Color(0xFF94A3B8)],
    'gold':      [Color(0xFFD97706), Color(0xFFFDE68A)],
    'platinum':  [Color(0xFF334155), Color(0xFF64748B)],
    'diamond':   [Color(0xFF3D5BD9), Color(0xFF7DD3FC)],
    'legendary': [Color(0xFF2B3A8C), Color(0xFFEC4899)],
  };

  // ── Glassmorphism ──────────────────────────────────────────────────────────
  static BoxDecoration glassDecoration({
    Color color = Colors.white,
    double opacity = 0.12,
    double borderOpacity = 0.2,
    double radius = 20,
  }) =>
      BoxDecoration(
        color: color.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: color.withValues(alpha: borderOpacity)),
      );

  // ── Spacing ────────────────────────────────────────────────────────────────
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32, xxl = 48;

  // ── Border radii ───────────────────────────────────────────────────────────
  static const double radiusSm   = 10;
  static const double radiusMd   = 16;
  static const double radiusLg   = 22;
  static const double radiusXl   = 28;
  static const double radiusFull = 999;

  // ── Shadows ────────────────────────────────────────────────────────────────
  static List<BoxShadow> get shadowSm => [
    BoxShadow(color: primary.withValues(alpha: 0.10), blurRadius: 10, offset: const Offset(0, 3)),
  ];

  static List<BoxShadow> get shadowMd => [
    BoxShadow(color: primary.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 6)),
    BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4, offset: const Offset(0, 1)),
  ];

  static List<BoxShadow> get shadowLg => [
    BoxShadow(color: primary.withValues(alpha: 0.22), blurRadius: 32, offset: const Offset(0, 10)),
    BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2)),
  ];

  static List<BoxShadow> cardShadow() => [
    BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 4, offset: const Offset(0, 2)),
    BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 16, offset: const Offset(0, 6)),
  ];

  static List<BoxShadow> coloredShadow(Color c, {double alpha = 0.30}) => [
    BoxShadow(color: c.withValues(alpha: alpha), blurRadius: 16, offset: const Offset(0, 5)),
  ];

  // ── Typography (Poppins) ───────────────────────────────────────────────────
  static TextStyle get displayLarge => GoogleFonts.poppins(
    fontSize: 32, fontWeight: FontWeight.w700, color: textPrimary,
    letterSpacing: -0.8, height: 1.05,
  );

  static TextStyle get headlineMedium => GoogleFonts.poppins(
    fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary,
    letterSpacing: -0.3, height: 1.25,
  );

  static TextStyle get titleLarge => GoogleFonts.poppins(
    fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary, height: 1.4,
  );

  static TextStyle get titleMedium => GoogleFonts.poppins(
    fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary, height: 1.4,
  );

  static TextStyle get bodyLarge => GoogleFonts.poppins(
    fontSize: 15, fontWeight: FontWeight.w400, color: textPrimary, height: 1.65,
  );

  static TextStyle get bodyMedium => GoogleFonts.poppins(
    fontSize: 13, fontWeight: FontWeight.w400, color: textSecondary, height: 1.5,
  );

  static TextStyle get labelMedium => GoogleFonts.poppins(
    fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary, letterSpacing: 0.2,
  );

  static TextStyle get labelSmall => GoogleFonts.poppins(
    fontSize: 11, fontWeight: FontWeight.w500, color: textHint, letterSpacing: 0.3,
  );

  // ── Full MaterialApp theme — LIGHT ────────────────────────────────────────
  static ThemeData get theme => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: rose,
      tertiary: accent,
      surface: cardBg,
      error: error,
    ),
    useMaterial3: true,
    scaffoldBackgroundColor: surface,
    fontFamily: GoogleFonts.poppins().fontFamily,
    textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: textPrimary,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 20, fontWeight: FontWeight.w700,
        color: textPrimary, letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardBg, elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: divider, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF5F5FF),
      contentPadding: const EdgeInsets.symmetric(horizontal: md, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: divider, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: error, width: 1.5),
      ),
      labelStyle: const TextStyle(color: textHint),
      hintStyle: const TextStyle(color: textHint),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: lg, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: BorderSide(color: primary.withValues(alpha: 0.5), width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: lg, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardBg,
      indicatorColor: primary.withValues(alpha: 0.15),
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: ChipThemeData(
      selectedColor: primary,
      checkmarkColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: sm, vertical: xs),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusFull)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
      actionTextColor: blue300,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
    dialogTheme: DialogThemeData(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _VCPageTransition(),
        TargetPlatform.iOS:     _VCPageTransition(),
        TargetPlatform.windows: _VCPageTransition(),
        TargetPlatform.macOS:   _VCPageTransition(),
        TargetPlatform.linux:   _VCPageTransition(),
      },
    ),
  );
}

// ── Custom page transition ─────────────────────────────────────────────────────
// Subtle fade + 4% upward rise — feels native without being distracting.
class _VCPageTransition extends PageTransitionsBuilder {
  const _VCPageTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(position: slide, child: child),
    );
  }
}
