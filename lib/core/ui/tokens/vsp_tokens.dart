// LEGACY COMPATIBILITY LAYER
//
// Design System V2 lives in `vsp_design_tokens.dart`.
// Do not add new visual tokens here. Existing aliases remain temporarily
// to keep the large feature tree source-compatible during migration.
//
// Migration target: Primitive → Semantic → Component → Pattern → Screen.
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../utils/device_performance.dart';
import 'vsp_design_tokens.dart';

/// ⚠️ ممنوع استخدام Colors.green أو أي hex أخضر مباشر في أي مكان بالتطبيق.
/// الأخضر الوحيد المعتمد هو accent (#9FDF02) أو accentSoft.
/// أي خلفية دائرية محايدة لازم تستخدم iconBadgeBg.
class VSPColors {
  static const Color background = VSPDSSemanticColors.background;
  static const Color surface = VSPDSSemanticColors.surface;
  static const Color surfaceAlt = VSPDSSemanticColors.surfaceRaised;
  static const surfaceLight = surfaceAlt; 
  static const Color accent = VSPDSSemanticColors.accent;
  static const primary = accent;
  static const Color accentSoft = VSPDSSemanticColors.accentSoft;
  static const Color accentMuted = VSPDSColors.voltGreenMuted;
  static const Color accentGlow = VSPDSColors.glassGlow;

  /// خلفية دائرية موحدة لأي أيقونة داخل شارة/badge/status circle
  static const iconBadgeBg = surfaceAlt; // #27272A الفحمي
  static const iconBadgeBgElevated = Color(0xFF323238); // درجة أفتح شوية لو محتاج تباين أعلى فوق surface

  static const Color textPrimary = VSPDSSemanticColors.textPrimary;
  static const Color textSecondary = VSPDSSemanticColors.textSecondary;
  static const Color textMuted = VSPDSSemanticColors.textMuted;
  static const Color divider = VSPDSSemanticColors.border;
  static const Color inputFill = VSPDSSemanticColors.inputFill;
  static const Color error = VSPDSSemanticColors.error;
  static const success = accent; // Unified green: single source of truth for positive states
  static const Color warning = VSPDSSemanticColors.warning;
  static const Color info = VSPDSSemanticColors.info;
  static const Color whatsApp = VSPDSSemanticColors.accent;
  static const Color proAccent = accent; // Unified to Neon Green (#9FDF02)
  static const Color proAccentSoft = accentSoft; // 12% Neon Green Tint

  // Aliased to clean surface tokens to completely eliminate legacy muddy olive tints
  static const cardGreen = surfaceAlt;
  static const cardDarkGreen = surface;
  static const white12 = Color(0x1FFFFFFF);
  static const white38 = Color(0x61FFFFFF);
  static const white = Color(0xFFFFFFFF);
  
  // Podiums & Medals
  static const Color medalGold = Color(0xFFFFD700);
  static const Color medalSilver = Color(0xFFC0C0C0);
  static const Color medalBronze = Color(0xFFCD7F32);
  
  static const Color borderLight = Color(0x1FFFFFFF); 
  static const Color borderAccent = Color(0x409FDF02);
  static const Color borderMedium = Color(0x33262626); 
  static const Color glassSurface = Color(0x73141417); 
  static const Color glassSurfaceAlt = Color(0x991C1C20); 
  static const Color glassBorder = Color(0x26FFFFFF); 
  static const Color glassBorderAccent = Color(0x409FDF02); 
  static const Color glassGlow = Color(0x1F9FDF02); 
  static const double glassBlurSigma = 16.0; 
  static const Color black80 = Color(0xCC000000); 
  static const Color white24 = Color(0x3DFFFFFF); 

  static const RadialGradient backgroundAura = RadialGradient(
    center: Alignment(-0.4, -0.2),
    radius: 1.2,
    colors: [
      Color(0x1F9FDF02), // subtle accent glow instead of murky olive
      Color(0xFF09090B),
    ],
    stops: [0.0, 0.7],
  );

  static const surfaceGradient = LinearGradient(
    colors: [Color(0xFF18181B), Color(0xFF27272A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class VSPRadius {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0; 
  static const double lg = 24.0; 
  static const double xl = 32.0; 
  static const double full = 999.0;

  /// Centralized Component Tokens
  /// Modifying any token below instantly updates all matching components across the entire app!
  static const double button = full; // All primary, secondary, and social buttons
  static const double card = lg; // All stadium cards, team cards, match cards, containers
  static const double input = md; // All text fields and input boxes
  static const double chip = sm; // All filter chips, tags, position badges
  static const double dialog = xl; // All popup dialogs and modals
  static const double bottomSheet = xl; // All bottom sheets
  static const double sheet = bottomSheet;
}

class VSPSize {
  /// Standard Unified Height (56.0px) for All Single-Line Input Fields
  static const double inputHeight = 56.0;

  /// Standard Unified Height (56.0px) for All Primary, Secondary & Social Buttons
  static const double buttonHeight = 56.0;
}

class VSPSpacing {
  // Backward-compatible tokens retained for existing feature code.
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;

  // Canonical 8px visual grid used by new/refined screens.
  static const double grid1 = 8.0;
  static const double grid2 = 16.0;
  static const double grid3 = 24.0;
  static const double grid4 = 32.0;
  static const double page = grid2;
  static const double section = grid3;
  static const double actionGap = grid1;
}

/// Shared geometry for the floating bottom navigation and content that must clear it.
/// Keeping these values in one place prevents nested Scaffolds from drifting apart.
/// @deprecated Use VSPDSBottomNavMetrics. Retained only as a source-compatible alias.
class VSPBottomNavBarMetrics {
  static const double height = VSPDSBottomNavMetrics.height;
  static const double bottomMargin = VSPDSBottomNavMetrics.bottomMargin;
  static const double contentClearance = VSPDSBottomNavMetrics.contentClearance;
  static const double fabBottomOffset = VSPDSBottomNavMetrics.fabBottomOffset;
}

class VSPStates {
  static const double disabledOpacity = 0.38;
  static const double pressedOverlayOpacity = 0.12;

  static Color disabled(Color base) => base.withValues(alpha: disabledOpacity);
  static Color pressedOverlay() => Colors.white.withValues(alpha: pressedOverlayOpacity);
}

class VSPShadow {
  static const BoxShadow subtle = BoxShadow(
    color: Color(0x40000000),
    blurRadius: 12,
    offset: Offset(0, 4),
  );
  static const BoxShadow medium = BoxShadow(
    color: Color(0x59000000),
    blurRadius: 20,
    offset: Offset(0, 8),
  );
  static const BoxShadow strong = BoxShadow(
    color: Color(0x73000000),
    blurRadius: 32,
    offset: Offset(0, 12),
  );

  static List<BoxShadow> get subtleList => [subtle];
  static List<BoxShadow> get mediumList => [medium];
  static List<BoxShadow> get strongList => [strong];
}

class VSPGlass {
  static bool get shouldUseBlur => DevicePerformance.tier != DeviceTier.low;

  static BoxDecoration bottomBarDecoration() {
    if (shouldUseBlur) {
      return const BoxDecoration(color: VSPColors.glassSurface);
    }
    return BoxDecoration(color: VSPColors.surface.withValues(alpha: 0.96));
  }
}

class VSPTypography {
  static const TextStyle numericStyle = TextStyle(
    fontFamily: 'Poppins',
    fontFamilyFallback: ['Tajawal', 'sans-serif'],
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class VSPConstants {
 /// Centralized Active Sports Control
 /// Currently: Football only. Future sports (e.g. 'Padel') can be enabled here.
 static const List<String> activeSports = ['Football'];
 static const List<String> sports = activeSports;
}

class SportPosition {
 final String code;
 final String nameAr;
 final String nameEn;
 const SportPosition({required this.code, required this.nameAr, required this.nameEn});
}

class SportPositionsRegistry {
 static const Map<String, List<SportPosition>> positions = {
 'Football': [
 SportPosition(code: 'GK', nameAr: 'حارس مرمى', nameEn: 'Goalkeeper'),
 SportPosition(code: 'DF', nameAr: 'مدافع', nameEn: 'Defender'),
 SportPosition(code: 'MF', nameAr: 'وسط', nameEn: 'Midfielder'),
 SportPosition(code: 'FW', nameAr: 'مهاجم', nameEn: 'Forward'),
 ],
 'Padel': [
 SportPosition(code: 'Drive', nameAr: 'يمين (Drive)', nameEn: 'Drive'),
 SportPosition(code: 'Revés', nameAr: 'يسار (Revés)', nameEn: 'Revés'),
 SportPosition(code: 'All-Round', nameAr: 'شامل (All-Round)', nameEn: 'All-Round'),
 ],
 'Basketball': [
 SportPosition(code: 'PG', nameAr: 'صانع ألعاب (PG)', nameEn: 'Point Guard'),
 SportPosition(code: 'SG', nameAr: 'مدافع مسدد (SG)', nameEn: 'Shooting Guard'),
 SportPosition(code: 'SF', nameAr: 'جناح (SF)', nameEn: 'Small Forward'),
 SportPosition(code: 'PF', nameAr: 'لاعب هجوم قوي (PF)', nameEn: 'Power Forward'),
 SportPosition(code: 'C', nameAr: 'لاعب ارتكاز (C)', nameEn: 'Center'),
 ],
 'Volleyball': [
 SportPosition(code: 'Setter', nameAr: 'مُعِد', nameEn: 'Setter'),
 SportPosition(code: 'Spiker', nameAr: 'ضارب', nameEn: 'Spiker'),
 SportPosition(code: 'Libero', nameAr: 'ليبرو', nameEn: 'Libero'),
 SportPosition(code: 'Blocker', nameAr: 'حائط صد', nameEn: 'Blocker'),
 ],
 'Handball': [
 SportPosition(code: 'GK', nameAr: 'حارس مرمى', nameEn: 'Goalkeeper'),
 SportPosition(code: 'Wing', nameAr: 'جناح', nameEn: 'Wing'),
 SportPosition(code: 'Back', nameAr: 'ظهير', nameEn: 'Back'),
 SportPosition(code: 'Pivot', nameAr: 'دائرة', nameEn: 'Pivot'),
 SportPosition(code: 'Playmaker', nameAr: 'صانع ألعاب', nameEn: 'Playmaker'),
 ],
 };

 static String getDefaultPosition(String sport) {
 switch (sport) {
 case 'Padel':
 return 'All-Round';
 case 'Basketball':
 return 'SF';
 case 'Volleyball':
 return 'Spiker';
 case 'Handball':
 return 'Wing';
 case 'Football':
 default:
 return 'FW';
 }
 }

 static List<SportPosition> getPositionsForSport(String sport) {
 return positions[sport] ?? positions['Football']!;
 }
}

class VSPScrollPadding {
  /// Calculates bottom padding for scroll views to scroll past floating navbar or bottom action bars cleanly.
  static double bottom(BuildContext context, {bool hasFloatingNavBar = false, double extra = 8.0}) {
    final double safeBottom = MediaQuery.of(context).padding.bottom;
    if (hasFloatingNavBar) {
      // 64 navbar height + 12 bottom margin + safeArea inset + snug clearance (~96px)
      return VSPBottomNavBarMetrics.height + VSPBottomNavBarMetrics.bottomMargin + safeBottom + extra;
    }
    return safeBottom + extra;
  }

  static EdgeInsets forList(BuildContext context, {bool hasFloatingNavBar = false, double horizontal = 16.0, double top = 16.0, double extra = 8.0}) {
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom(context, hasFloatingNavBar: hasFloatingNavBar, extra: extra));
  }
}
