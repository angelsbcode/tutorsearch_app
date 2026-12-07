import 'package:flutter/material.dart';

class AppColors {
  static const Color primario = Color.fromARGB(255, 63, 81, 168);
  static const Color primarioOscuro = Color(0xFF293C9B);
  static const Color primarioSuave = Color(0xFFEEF1FF);
  static const Color primarioClaro = Colors.white;
  static const Color transparente = Colors.transparent;
  static const Color acento = Color.fromARGB(255, 201, 235, 233);
  static const Color fondo = Color.fromARGB(255, 248, 249, 253);
  static const Color superficie = Colors.white;
  static const Color superficieSuave = Color(0xFFE9EEF9);
  static const Color borde = Color(0xFFDCE4EF);
  static const Color bordeSuave = Color(0xFFE5E9EE);
  static const Color textoPrincipal = Color.fromARGB(255, 29, 30, 41);
  static const Color textoSecundario = Color.fromARGB(255, 112, 116, 131);
  static const Color textoMedio = Color(0xFF52657F);
  static const Color textoTerciario = Color(0xFF8A9BB5);
  static const Color textoDeshabilitado = Color(0xFF94A3B8);
  static const Color sombra = Color(0x140F2344);

  static const Color exito = Color(0xFF118568);
  static const Color exitoSuave = Color(0xFFE2F7F1);
  static const Color advertencia = Color(0xFFAD6C00);
  static const Color advertenciaSuave = Color(0xFFFFF2D8);
  static const Color error = Color(0xFFB54747);
  static const Color errorSuave = Color(0xFFFFE7E7);
  static const Color informacion = primario;
  static const Color informacionSuave = primarioSuave;
  static const Color estrella = Color(0xFFFFB020);
  static const Color avatarCalido = Color(0xFFC0522A);
  static const Color avatarVioleta = Color(0xFF7546A8);
  static const List<Color> coloresAvatar = [
    primario,
    exito,
    avatarCalido,
    avatarVioleta,
  ];
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
}

class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
}

class AppTextStyles {
  static const TextStyle tituloPagina = TextStyle(
    color: AppColors.textoPrincipal,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
  );
  static const TextStyle tituloSeccion = TextStyle(
    color: AppColors.textoPrincipal,
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );
  static const TextStyle tituloTarjeta = TextStyle(
    color: AppColors.textoPrincipal,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle cuerpo = TextStyle(
    color: AppColors.textoPrincipal,
    fontSize: 16,
  );
  static const TextStyle cuerpoSecundario = TextStyle(
    color: AppColors.textoSecundario,
    fontSize: 14,
  );
  static const TextStyle cuerpoMedio = TextStyle(
    color: AppColors.textoMedio,
    fontSize: 14,
  );
  static const TextStyle textoAuxiliar = TextStyle(
    color: AppColors.textoSecundario,
    fontSize: 12,
  );
  static const TextStyle etiqueta = TextStyle(
    color: AppColors.textoPrincipal,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.fondo,
    canvasColor: AppColors.superficie,
    dividerColor: AppColors.borde,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primario,
      primary: AppColors.primario,
      secondary: AppColors.acento,
      surface: AppColors.fondo,
      error: AppColors.error,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.fondo,
      foregroundColor: AppColors.textoPrincipal,
      elevation: 0,
      centerTitle: true,
    ),
    textTheme: const TextTheme(
      headlineLarge: AppTextStyles.tituloPagina,
      headlineSmall: AppTextStyles.tituloSeccion,
      titleLarge: AppTextStyles.tituloSeccion,
      titleMedium: AppTextStyles.tituloTarjeta,
      bodyLarge: AppTextStyles.cuerpo,
      bodyMedium: AppTextStyles.cuerpoSecundario,
      bodySmall: AppTextStyles.textoAuxiliar,
      labelLarge: AppTextStyles.etiqueta,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primario,
        foregroundColor: AppColors.primarioClaro,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primario,
        foregroundColor: AppColors.primarioClaro,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        textStyle: AppTextStyles.etiqueta.copyWith(
          color: AppColors.primarioClaro,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primario,
        side: const BorderSide(color: AppColors.borde),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        textStyle: AppTextStyles.etiqueta.copyWith(color: AppColors.primario),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.superficie,
      hintStyle: AppTextStyles.textoAuxiliar.copyWith(
        color: AppColors.textoTerciario,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.primario, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.superficie,
      indicatorColor: AppColors.primarioSuave,
      labelTextStyle: WidgetStatePropertyAll(AppTextStyles.textoAuxiliar),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textoPrincipal,
      contentTextStyle: AppTextStyles.cuerpoSecundario.copyWith(
        color: AppColors.primarioClaro,
      ),
      behavior: SnackBarBehavior.floating,
    ),
    cardTheme: CardThemeData(
      color: AppColors.superficie,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
    ),
  );
}
