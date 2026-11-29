import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cores da marca CubicoDesign3D.
abstract final class AppColors {
  static const black = Color(0xFF18181B);
  static const background = Color(0xFFF4F3EF);
  static const orange = Color(0xFFC2410C); // provisório até haver cor oficial

  // Cores com significado. Todas as de texto têm contraste ≥ 4,5:1 com o fundo
  // e com os cartões (prova: test/app/theme_contrast_test.dart).
  static const danger = Color(0xFFB91C1C); // atrasada, prejuízo, erro
  static const success = Color(0xFF15803D); // pago, lucro no gráfico
  static const successOnDark = Color(0xFF4ADE80); // o mesmo verde sobre fundo escuro
  static const orangeOnDark = Color(0xFFFDBA74); // o laranja da marca sobre fundo escuro (caixa do gráfico)
  static const warning = Color(0xFFB45309); // por pagar, avisos
  static const warningSurface = Color(0xFFFEF3C7); // fundo de um aviso
  static const warningBorder = Color(0xFFF59E0B);
  static const textMuted = Color(0xFF62626B); // texto secundário (o 71717A dava 4,35:1, abaixo do mínimo)
  static const border = Color(0xFFE4E4E7);

  // Barra lateral escura
  static const sidebarText = Color(0xFFA1A1AA);
  static const sidebarSelected = Color(0xFF27272A);
  static const sidebarLine = Color(0xFF3F3F46);

  // Estados das encomendas (texto da etiqueta; o fundo é a mesma cor a 12 %)
  static const statusPending = Color(0xFF92400E);
  static const statusInProduction = Color(0xFF1E40AF);
  static const statusReady = Color(0xFF3730A3);
  static const statusShipped = Color(0xFF5B21B6);
  static const statusDelivered = Color(0xFF166534);
  static const statusCancelled = Color(0xFF52525B);
}

/// Estilos de texto que não pertencem ao TextTheme.
abstract final class AppTextStyles {
  /// Valores, nº de encomenda e SKU.
  static TextStyle get mono => GoogleFonts.jetBrainsMono();
  static TextStyle get brand =>
      GoogleFonts.poppins(fontWeight: FontWeight.w600);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.orange,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );

  final base = ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    inputDecorationTheme: const InputDecorationTheme(
      // a etiqueta fica sempre por cima, esteja o campo vazio ou não
      floatingLabelBehavior: FloatingLabelBehavior.always,
      // fundo branco: o campo destaca-se do cartão (antes era transparente
      // sobre o rosado do cartão, e no telemóvel quase não se via)
      filled: true,
      fillColor: Colors.white,
      // caixas com cantos arredondados, como nos desenhos
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      // borda cinzenta-escura bem visível (contraste ≥ 3:1 com o branco)
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: Color(0xFF78716C)),
      ),
      // no campo onde se está a escrever, a borda fica laranja e mais grossa
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: AppColors.orange, width: 2),
      ),
      // a etiqueta ("Preço pago", "Cor"…) a escuro e mais forte
      labelStyle: TextStyle(color: AppColors.black, fontWeight: FontWeight.w600),
      floatingLabelStyle: TextStyle(color: AppColors.black, fontWeight: FontWeight.w600),
      // as ajudas por baixo podem ocupar até 3 linhas, em vez de serem cortadas
      helperMaxLines: 3,
      errorMaxLines: 3,
      isDense: true,
    ),
  );

  final manrope = GoogleFonts.manropeTextTheme(base.textTheme);

  return base.copyWith(
    textTheme: manrope.copyWith(
      displayLarge: GoogleFonts.poppins(textStyle: manrope.displayLarge),
      displayMedium: GoogleFonts.poppins(textStyle: manrope.displayMedium),
      displaySmall: GoogleFonts.poppins(textStyle: manrope.displaySmall),
      headlineLarge: GoogleFonts.poppins(textStyle: manrope.headlineLarge),
    ),
  );
}
