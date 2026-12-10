import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

enum AppButtonSize { large, medium, compact }

/// Uygulama genelindeki tüm butonların "Fırçalamayı Başlat" butonunun
/// 3-duraklı canlı gradient, ince cam kenarlık, parlama dairesi ve
/// çift katmanlı glow gölge temasını paylaşmasını sağlayan merkezi stil sınıfı.
class AppButtonStyles {
  static const double standardRadius = 14;
  static const double compactRadius = 11;
  static const double outlineWidth = 1.4;

  static double radiusFor(AppButtonSize size) =>
      size == AppButtonSize.compact ? compactRadius : standardRadius;

  static double minHeightFor(AppButtonSize size) {
    switch (size) {
      case AppButtonSize.large:
        return 48;
      case AppButtonSize.medium:
        return 44;
      case AppButtonSize.compact:
        return 36;
    }
  }

  static EdgeInsets paddingFor(AppButtonSize size) {
    switch (size) {
      case AppButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 12);
      case AppButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 14, vertical: 10);
      case AppButtonSize.compact:
        return const EdgeInsets.symmetric(horizontal: 10, vertical: 6);
    }
  }

  static TextStyle textStyleFor(AppButtonSize size) {
    final fontSize = switch (size) {
      AppButtonSize.large => 14.5,
      AppButtonSize.medium => 13.5,
      AppButtonSize.compact => 12.0,
    };
    return GoogleFonts.poppins(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.15,
    );
  }

  static Size _minSize(AppButtonSize size, bool fullWidth) =>
      Size(fullWidth ? double.infinity : 0, minHeightFor(size));

  static Color _disabledBg(bool isDark) =>
      isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.inputFillLight;

  static Color _disabledFg(bool isDark) => isDark
      ? Colors.white.withValues(alpha: 0.38)
      : AppColors.secondaryTextLight.withValues(alpha: 0.72);

  /// "Fırçalamayı Başlat" butonu ile birebir aynı Primary gradient paleti.
  static List<Color> primaryGradient(bool isDark) => isDark
      ? const [
          Color(0xFF1E6BF1),
          AppColors.primary,
          Color(0xFF00ACC1),
        ]
      : const [
          AppColors.primary,
          Color(0xFF1AA3FF),
          AppColors.tealLight,
        ];

  static List<Color> _gradientFor(Color base, bool isDark) {
    if (base == AppColors.primary) return primaryGradient(isDark);
    if (base == AppColors.greenSuccess) {
      return isDark
          ? const [Color(0xFF047857), Color(0xFF059669), AppColors.greenSuccess]
          : const [Color(0xFF059669), AppColors.greenSuccess, Color(0xFF34D399)];
    }
    if (base == AppColors.redMissed || base == AppColors.missedRed) {
      return isDark
          ? const [Color(0xFFB91C1C), Color(0xFFDC2626), AppColors.redMissed]
          : const [Color(0xFFDC2626), AppColors.redMissed, Color(0xFFF87171)];
    }
    if (base == AppColors.amberAccent) {
      return isDark
          ? const [Color(0xFFB45309), AppColors.amberAccent, Color(0xFFF59E0B)]
          : const [AppColors.amberAccent, Color(0xFFF59E0B), AppColors.amberLight];
    }
    if (base == AppColors.tealAccent) {
      return isDark
          ? const [Color(0xFF0F766E), AppColors.tealAccent, Color(0xFF14B8A6)]
          : const [AppColors.tealAccent, Color(0xFF14B8A6), AppColors.tealLight];
    }
    if (base == Colors.white) {
      return const [Colors.white, Color(0xFFF8FAFC), Color(0xFFEFF6FF)];
    }
    // Diğer özel renkler için yumuşak 3-duraklı açılım
    final hsl = HSLColor.fromColor(base);
    final darker =
        hsl.withLightness((hsl.lightness - 0.08).clamp(0.0, 1.0)).toColor();
    final lighter =
        hsl.withLightness((hsl.lightness + 0.10).clamp(0.0, 1.0)).toColor();
    return [darker, base, lighter];
  }

  /// Tüm dolgulu ElevatedButton'lara "Fırçalamayı Başlat" butonunun
  /// gradient + cam kenarlık + sağ üst parlama dairesi + glow gölge temasını uygular.
  static ButtonLayerBuilder gradientBackgroundBuilder({
    required Color baseColor,
    required double radius,
    bool showGlossOrb = true,
  }) {
    return (BuildContext context, Set<WidgetState> states, Widget? child) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final isDisabled = states.contains(WidgetState.disabled);
      final isPressed = states.contains(WidgetState.pressed);
      final borderRadius = BorderRadius.circular(radius);

      if (isDisabled) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: _disabledBg(isDark),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : AppColors.borderLight,
              width: 1,
            ),
          ),
          child: child,
        );
      }

      final colors = _gradientFor(baseColor, isDark);
      final isWhiteSurface = baseColor == Colors.white;
      final glowPrimary = isWhiteSurface ? AppColors.purpleAccent : baseColor;
      final glowSecondary = colors.last;

      return AnimatedOpacity(
        duration: const Duration(milliseconds: 90),
        opacity: isPressed ? 0.90 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
              stops: const [0.0, 0.55, 1.0],
            ),
            border: Border.all(
              color: isWhiteSurface
                  ? AppColors.purpleAccent.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: isDark ? 0.20 : 0.32),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: glowPrimary.withValues(
                  alpha: isWhiteSurface ? 0.16 : (isDark ? 0.36 : 0.28),
                ),
                blurRadius: 12,
                spreadRadius: -2,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: glowSecondary.withValues(
                  alpha: isWhiteSurface ? 0.08 : (isDark ? 0.14 : 0.18),
                ),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (showGlossOrb && !isWhiteSurface)
                  Positioned(
                    top: -18,
                    right: -12,
                    child: IgnorePointer(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  ),
                if (child != null) child,
              ],
            ),
          ),
        ),
      );
    };
  }

  /// Ana aksiyon butonu ("Fırçalamayı Başlat" Mavi → Cyan → Turkuaz gradient).
  static ButtonStyle primary(
    BuildContext context, {
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) =>
      filled(
        context,
        color: AppColors.primary,
        size: size,
        fullWidth: fullWidth,
      );

  /// Özel semantik renkli 3-duraklı gradient dolgulu buton.
  static ButtonStyle filled(
    BuildContext context, {
    required Color color,
    Color foregroundColor = Colors.white,
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = radiusFor(size);
    return ElevatedButton.styleFrom(
      backgroundColor: Colors.transparent,
      foregroundColor: foregroundColor,
      disabledBackgroundColor: Colors.transparent,
      disabledForegroundColor: _disabledFg(isDark),
      overlayColor: Colors.white.withValues(alpha: 0.20),
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      minimumSize: _minSize(size, fullWidth),
      padding: paddingFor(size),
      textStyle: textStyleFor(size),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    ).copyWith(
      backgroundBuilder: gradientBackgroundBuilder(
        baseColor: color,
        radius: radius,
      ),
    );
  }

  /// Onay / Kaydet / Tamamla aksiyonu (Yeşil gradient).
  static ButtonStyle success(
    BuildContext context, {
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) =>
      filled(
        context,
        color: AppColors.greenSuccess,
        size: size,
        fullWidth: fullWidth,
      );

  /// Sil / Sıfırla / Geri Çek gibi yıkıcı aksiyonlar (Kırmızı gradient).
  static ButtonStyle destructive(
    BuildContext context, {
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) =>
      filled(
        context,
        color: AppColors.redMissed,
        size: size,
        fullWidth: fullWidth,
      );

  /// Duraklat / Uyarı aksiyonu (Amber gradient).
  static ButtonStyle warning(
    BuildContext context, {
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) =>
      filled(
        context,
        color: AppColors.amberAccent,
        size: size,
        fullWidth: fullWidth,
      );

  /// Yumuşak cam-tint dolgulu ikincil buton.
  static ButtonStyle tonal(
    BuildContext context, {
    Color? color,
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = color ?? (isDark ? AppColors.primaryLight : AppColors.primary);
    final radius = radiusFor(size);
    return ElevatedButton.styleFrom(
      backgroundColor: accent.withValues(alpha: isDark ? 0.20 : 0.12),
      foregroundColor: accent,
      disabledBackgroundColor: _disabledBg(isDark),
      disabledForegroundColor: _disabledFg(isDark),
      elevation: 0,
      shadowColor: Colors.transparent,
      minimumSize: _minSize(size, fullWidth),
      padding: paddingFor(size),
      textStyle: textStyleFor(size),
      side: BorderSide(
        color: accent.withValues(alpha: isDark ? 0.36 : 0.24),
        width: 1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  /// OutlinedButton'lara "Fırçalamayı Başlat" temasının yumuşak cam-gradient
  /// versiyonunu (soft diagonal tint + parlama dairesi + ince glow) uygular.
  static ButtonLayerBuilder outlinedGlassBackgroundBuilder({
    required Color accentColor,
    required double radius,
  }) {
    return (BuildContext context, Set<WidgetState> states, Widget? child) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final isDisabled = states.contains(WidgetState.disabled);
      final isPressed = states.contains(WidgetState.pressed);
      final borderRadius = BorderRadius.circular(radius);

      if (isDisabled) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: _disabledBg(isDark),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.borderLight,
              width: outlineWidth,
            ),
          ),
          child: child,
        );
      }

      final colors = _gradientFor(accentColor, isDark);
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 90),
        opacity: isPressed ? 0.85 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.first.withValues(alpha: isDark ? 0.22 : 0.12),
                colors[1].withValues(alpha: isDark ? 0.16 : 0.08),
                colors.last.withValues(alpha: isDark ? 0.22 : 0.14),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
            border: Border.all(
              color: accentColor.withValues(alpha: isDark ? 0.72 : 0.78),
              width: outlineWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12),
                blurRadius: 10,
                spreadRadius: -2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: -18,
                  right: -12,
                  child: IgnorePointer(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(
                          alpha: isDark ? 0.08 : 0.28,
                        ),
                      ),
                    ),
                  ),
                ),
                if (child != null) child,
              ],
            ),
          ),
        ),
      );
    };
  }

  /// Aynı temanın cam-çerçeveli ikincil butonu (soft gradient tint + parlak border + glow).
  static ButtonStyle outlined(
    BuildContext context, {
    Color? color,
    AppButtonSize size = AppButtonSize.medium,
    bool fullWidth = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedColor =
        color ?? (isDark ? AppColors.primaryLight : AppColors.primary);
    final fg = (isDark && resolvedColor == AppColors.primary)
        ? AppColors.primaryLight
        : resolvedColor;
    final radius = radiusFor(size);
    return OutlinedButton.styleFrom(
      backgroundColor: Colors.transparent,
      foregroundColor: fg,
      disabledForegroundColor: _disabledFg(isDark),
      overlayColor: fg.withValues(alpha: 0.14),
      side: BorderSide.none,
      minimumSize: _minSize(size, fullWidth),
      padding: paddingFor(size),
      textStyle: textStyleFor(size),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    ).copyWith(
      backgroundBuilder: outlinedGlassBackgroundBuilder(
        accentColor: fg,
        radius: radius,
      ),
    );
  }

  /// Metin butonu (Dialog "İptal", ikincil aksiyonlar).
  static ButtonStyle text(
    BuildContext context, {
    Color? color,
    bool destructive = false,
    bool compact = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = destructive
        ? AppColors.redMissed
        : (color ?? (isDark ? AppColors.primaryLight : AppColors.primary));
    return TextButton.styleFrom(
      foregroundColor: fg,
      disabledForegroundColor: _disabledFg(isDark),
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      minimumSize: compact ? Size.zero : const Size(0, 40),
      tapTargetSize:
          compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
      textStyle: GoogleFonts.poppins(
        fontSize: compact ? 12.5 : 13.5,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
