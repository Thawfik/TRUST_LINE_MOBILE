import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'palette.dart';
import 'typographie.dart';

/// Thème unique de l'application.
///
/// Un seul thème clair, assumé : l'application sert souvent en extérieur, en
/// plein jour, et le contraste élevé prime sur la coquetterie du mode sombre.
/// La profondeur vient des ombres teintées d'encre et des dégradés de
/// [Palette], pas d'une accumulation de gris.
class ThemeTrust {
  const ThemeTrust._();

  /// Rayon standard des cartes et champs.
  static const double rayon = 18;
  static const double rayonPetit = 12;
  static const double rayonBouton = 15;

  static ThemeData get clair {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: Palette.fond,
      colorScheme: const ColorScheme.light(
        primary: Palette.encre,
        onPrimary: Colors.white,
        primaryContainer: Palette.encreClaire,
        onPrimaryContainer: Palette.texteSurEncre,
        secondary: Palette.accent,
        onSecondary: Palette.encre,
        secondaryContainer: Palette.accentVoile,
        onSecondaryContainer: Palette.accentProfond,
        surface: Palette.surface,
        onSurface: Palette.texte,
        surfaceContainerHighest: Palette.surfaceCreuse,
        error: Palette.danger,
        onError: Colors.white,
        errorContainer: Palette.dangerVoile,
        onErrorContainer: Palette.dangerProfond,
        outline: Palette.bordure,
        outlineVariant: Palette.bordureForte,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Palette.fond,
        foregroundColor: Palette.texte,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: Typo.sousTitre,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: Palette.texte,
        displayColor: Palette.texte,
      ),
      dividerTheme: const DividerThemeData(
        color: Palette.bordure,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: Palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: Palette.encre.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rayon),
          side: const BorderSide(color: Palette.bordure),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Palette.encre,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Palette.bordureForte,
          disabledForegroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          // Une ombre portée, teintée d'encre : le bouton principal se décolle
          // du fond sans avoir besoin d'une couleur plus criarde.
          elevation: 0,
          shadowColor: Colors.transparent,
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rayonBouton),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Palette.texte,
          backgroundColor: Palette.surface,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: Palette.bordureForte),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rayonBouton),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Palette.accentSombre,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Palette.surface,
        hintStyle: const TextStyle(color: Palette.texteFaible, fontSize: 15),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: _bordure(Palette.bordure),
        enabledBorder: _bordure(Palette.bordure),
        focusedBorder: _bordure(Palette.accent, epaisseur: 1.8),
        errorBorder: _bordure(Palette.danger),
        focusedErrorBorder: _bordure(Palette.danger, epaisseur: 1.8),
        errorStyle: const TextStyle(
          color: Palette.dangerProfond,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: Palette.accentSombre,
        selectionColor: Palette.accent.withValues(alpha: 0.24),
        selectionHandleColor: Palette.accentSombre,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Palette.surface,
        selectedColor: Palette.encre,
        side: const BorderSide(color: Palette.bordure),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Palette.texteDoux,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rayonPetit),
        ),
        showCheckmark: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: Palette.encre,
        contentTextStyle: const TextStyle(
          color: Palette.texteSurEncre,
          fontSize: 14,
        ),
        actionTextColor: Palette.accentVif,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rayonPetit),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rayon),
        ),
        titleTextStyle: Typo.sousTitre,
        contentTextStyle: Typo.corps,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Palette.accent,
        linearTrackColor: Palette.surfaceEnfoncee,
        circularTrackColor: Palette.surfaceEnfoncee,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.selected)
              ? Colors.white
              : Palette.surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.selected)
              ? Palette.accent
              : Palette.bordureForte,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  static OutlineInputBorder _bordure(Color couleur, {double epaisseur = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(rayonBouton),
        borderSide: BorderSide(color: couleur, width: epaisseur),
      );
}