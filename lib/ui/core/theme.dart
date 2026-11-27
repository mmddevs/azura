import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Gris très clair, blanc, noir et rouge.
abstract final class AzColors {
  static const bg = Color(0xFFF1F1F3);
  static const surface = Color(0xFFFFFFFF);
  static const tint = Color(0xFFF1F1F3);
  static const line = Color(0xFFE6E6EA);
  static const accent = Color(0xFFEF4745);
  static const accentDeep = Color(0xFFC92F33);
  static const ink = Color(0xFF17171A);
  static const inkSoft = Color(0xFF77787F);
  static const success = Color(0xFF0B7A52);
  static const danger = Color(0xFFC02B45);
}

abstract final class AzTheme {
  /// Désactivé dans les tests : pas de téléchargement de polices.
  static bool useGoogleFonts = true;

  static const radius = 24.0;
  static const gutter = 20.0;

  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _base(double size, Color color, FontWeight weight, double tracking) => TextStyle(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.15,
    letterSpacing: size * tracking,
    fontFeatures: _tabular,
  );

  /// Titres.
  static TextStyle display(
    double size, {
    Color color = AzColors.ink,
    FontWeight weight = FontWeight.w700,
  }) {
    final base = _base(size, color, weight, -0.01);
    return useGoogleFonts ? GoogleFonts.urbanist(textStyle: base) : base;
  }

  /// Montants et numéros : chasse fixe.
  static TextStyle mono(
    double size, {
    Color color = AzColors.ink,
    FontWeight weight = FontWeight.w500,
  }) {
    // En chasse fixe, l'espace avant « € » est aussi large qu'un chiffre.
    final base = _base(size, color, weight, -0.04).copyWith(wordSpacing: -size * 0.32);
    return useGoogleFonts ? GoogleFonts.dmMono(textStyle: base) : base;
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AzColors.accent).copyWith(
      primary: AzColors.accent,
      surface: AzColors.surface,
      onSurface: AzColors.ink,
      onSurfaceVariant: AzColors.inkSoft,
      outlineVariant: AzColors.line,
      error: AzColors.danger,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    var text = base.textTheme.apply(bodyColor: AzColors.ink, displayColor: AzColors.ink);
    if (useGoogleFonts) text = GoogleFonts.urbanistTextTheme(text);

    return base.copyWith(
      scaffoldBackgroundColor: AzColors.bg,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _RiseTransition(),
          TargetPlatform.linux: _RiseTransition(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: _RiseTransition(),
        },
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AzColors.accent,
        selectionColor: Color(0x40EF4745),
        selectionHandleColor: AzColors.accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AzColors.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: display(18),
        iconTheme: const IconThemeData(color: AzColors.ink),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AzColors.ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AzColors.line,
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AzColors.surface,
        hintStyle: const TextStyle(color: AzColors.inkSoft),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AzColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AzColors.accent, width: 2),
        ),
      ),
      sliderTheme: SliderThemeData(
        tickMarkShape: SliderTickMarkShape.noTickMark,
        inactiveTrackColor: AzColors.tint,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AzColors.accent : const Color(0xFFC6C8D0),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AzColors.bg,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AzColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

/// La nouvelle page monte et s'éclaircit pendant que l'ancienne recule.
class _RiseTransition extends PageTransitionsBuilder {
  const _RiseTransition();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 460);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutQuint,
      reverseCurve: Curves.easeInCubic,
    );
    final recede = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 0.94).animate(recede),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: const Interval(0, 0.6)),
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.09), end: Offset.zero).animate(enter),
          child: child,
        ),
      ),
    );
  }
}
