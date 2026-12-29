import 'package:cheapcheap/models/widget_models.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared theme construction for the app, the widget configuration activity
/// and the widget snapshot palette.
final class AppTheme {
  AppTheme._();

  static const List<FlexScheme> schemes = [
    FlexScheme.mandyRed,
    FlexScheme.deepBlue,
    FlexScheme.mango,
    FlexScheme.hippieBlue,
    FlexScheme.wasabi,
  ];

  static ThemeData light({int themeIndex = 0}) {
    return _build(scheme: _schemeFor(themeIndex), brightness: Brightness.light);
  }

  static ThemeData dark({int themeIndex = 0}) {
    return _build(scheme: _schemeFor(themeIndex), brightness: Brightness.dark);
  }

  static ThemeMode resolveMode(String mode) {
    switch (mode) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  /// Builds only the semantic widget palette without constructing a text
  /// theme (so snapshot generation does not touch Google Fonts).
  static WidgetPalette palette({
    required int themeIndex,
    required Brightness brightness,
  }) {
    final scheme = _schemeFor(themeIndex);
    final theme = brightness == Brightness.dark
        ? FlexThemeData.dark(
            scheme: scheme,
            surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
            blendLevel: 12,
            useMaterial3: true,
          )
        : FlexThemeData.light(
            scheme: scheme,
            surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
            blendLevel: 12,
            useMaterial3: true,
          );
    return paletteFor(theme);
  }

  static WidgetPalette paletteFor(ThemeData theme) {
    final scheme = theme.colorScheme;
    final positive = theme.brightness == Brightness.dark
        ? const Color(0xFF81C784)
        : const Color(0xFF1B5E20);
    return WidgetPalette(
      surface: scheme.surface.toARGB32(),
      onSurface: scheme.onSurface.toARGB32(),
      primary: scheme.primary.toARGB32(),
      onPrimary: scheme.onPrimary.toARGB32(),
      error: scheme.error.toARGB32(),
      onError: scheme.onError.toARGB32(),
      outline: scheme.outlineVariant.toARGB32(),
      warning: scheme.error.toARGB32(),
      warningContainer: scheme.errorContainer.toARGB32(),
      onWarningContainer: scheme.onErrorContainer.toARGB32(),
      positive: positive.toARGB32(),
    );
  }

  static FlexScheme _schemeFor(int themeIndex) {
    return schemes[themeIndex % schemes.length];
  }

  static ThemeData _build({
    required FlexScheme scheme,
    required Brightness brightness,
  }) {
    final textTheme = GoogleFonts.spaceGroteskTextTheme();
    if (brightness == Brightness.dark) {
      return FlexThemeData.dark(
        scheme: scheme,
        surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
        blendLevel: 12,
        textTheme: textTheme,
        useMaterial3: true,
      );
    }
    return FlexThemeData.light(
      scheme: scheme,
      surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
      blendLevel: 12,
      textTheme: textTheme,
      useMaterial3: true,
    );
  }
}
