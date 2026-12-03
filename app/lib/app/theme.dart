import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cores da marca CubicoDesign3D — design system «Oficina da marca»
/// (docs/superpowers/specs/2026-11-29-design-system-oficina-design.md).
///
/// A marca: logotipo a preto e branco, o dourado do filamento Bambu PLA Gold 10401 e o creme
/// da loja Etsy. Todas as cores de texto têm contraste ≥ 4,5:1 com os fundos claros
/// (prova: test/app/theme_contrast_test.dart).
abstract final class AppColors {
  // Fundos
  static const background = Color(0xFFFAF8F5); // creme da loja Etsy: o fundo das páginas
  static const surface = Color(0xFFFFFFFF); // cartões, diálogos, campos
  static const surfaceMuted = Color(0xFFF3EFE8); // zonas secundárias, cabeçalhos de tabela
  static const border = Color(0xFFE7E2D9); // contorno dos cartões e divisórias
  static const fieldBorder = Color(0xFF78716C); // contorno dos campos (≥ 3:1 com o branco)

  // Tinta e texto
  static const ink = Color(0xFF1A1A1A); // texto principal e botão principal
  static const onInk = Color(0xFFFAF8F5); // texto sobre a tinta
  static const textMuted = Color(0xFF5F5B54); // texto secundário

  // Dourado do filamento
  // ATENÇÃO: o `gold` sobre fundo claro dá 1,7:1. É SÓ preenchimento (seleção, destaque,
  // indicador), sempre com texto `ink` por cima e nunca como única pista de um estado.
  static const gold = Color(0xFFE4BD68);
  static const goldText = Color(0xFF8A6413); // o dourado legível: nº da encomenda, ligações, «Vendas»
  static const goldSurface = Color(0xFFF8EFD9); // fundo suave de um item selecionado

  // Cores com significado
  static const danger = Color(0xFFB91C1C); // atrasada, prejuízo, erro
  static const success = Color(0xFF166534); // pago, lucro no gráfico
  static const successOnDark = Color(0xFF4ADE80); // o mesmo verde sobre fundo escuro
  static const warning = Color(0xFF92400E); // por pagar, avisos
  static const warningSurface = Color(0xFFFEF3C7); // fundo de um aviso
  static const warningBorder = Color(0xFFF59E0B);

  // Barra lateral escura
  static const sidebar = Color(0xFF111111);
  static const sidebarSelected = Color(0xFF2A2722);
  static const sidebarText = Color(0xFFA1A1AA);
  static const sidebarLine = Color(0xFF3F3F46);
  static const sidebarAccent = gold; // indicador do item ativo (10,6:1 no preto)

  // Estados das encomendas (texto da etiqueta; o fundo é a mesma cor a 12 %)
  static const statusPending = Color(0xFF92400E);
  static const statusInProduction = Color(0xFF1E40AF);
  static const statusReady = Color(0xFF3730A3);
  static const statusShipped = Color(0xFF5B21B6);
  static const statusDelivered = Color(0xFF166534);
  static const statusCancelled = Color(0xFF52525B);
}

/// As cores com significado que o `ColorScheme` do Material não tem (sucesso e aviso).
/// Vivem no tema como extensão: os ecrãs leem-nas com `AppStatusColors.of(context)`,
/// sem cores fixas no código (o resto vem de `Theme.of(context).colorScheme`).
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({required this.success, required this.warning});

  final Color success; // subiu, pago, lucro
  final Color warning; // por pagar, avisos

  /// As da marca (as mesmas do `AppColors`).
  static const brand = AppStatusColors(success: AppColors.success, warning: AppColors.warning);

  /// As do tema; num ecrã sem o tema da app (alguns testes), as da marca.
  static AppStatusColors of(BuildContext context) => Theme.of(context).extension<AppStatusColors>() ?? brand;

  @override
  AppStatusColors copyWith({Color? success, Color? warning}) =>
      AppStatusColors(success: success ?? this.success, warning: warning ?? this.warning);

  @override
  AppStatusColors lerp(AppStatusColors? other, double t) {
    if (other == null) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

/// Cantos com nome. Nada de `BorderRadius.circular(<número>)` fora daqui.
abstract final class AppRadius {
  static const double sm = 6; // caixinhas, legendas
  static const double md = 8; // campos, botões
  static const double lg = 12; // cartões
  static const double xl = 16; // diálogos, folhas que sobem do fundo
  static const double pill = 999; // etiquetas redondas

  static final small = BorderRadius.circular(sm);
  static final medium = BorderRadius.circular(md);
  static final large = BorderRadius.circular(lg);
  static final extraLarge = BorderRadius.circular(xl);
  static final round = BorderRadius.circular(pill);
}

/// Espaçamentos com nome: escala de 4.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16; // dentro dos cartões
  static const double xl = 24; // margem da página no ecrã grande
  static const double xxl = 32;
}

/// Estilos de texto que não pertencem ao TextTheme.
abstract final class AppTextStyles {
  /// Valores, nº de encomenda e SKU.
  static TextStyle get mono => GoogleFonts.jetBrainsMono();
  static TextStyle get brand => GoogleFonts.poppins(fontWeight: FontWeight.w600);
}

/// O esquema de cores do Material 3, com as cores da marca nos papéis que os componentes usam.
/// Público para os testes conferirem sem carregar as letras do Google Fonts.
ColorScheme buildColorScheme() {
  return ColorScheme.fromSeed(seedColor: AppColors.gold).copyWith(
    primary: AppColors.ink, // botões principais, foco
    onPrimary: AppColors.onInk,
    primaryContainer: AppColors.goldSurface,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.goldText,
    onSecondary: AppColors.surface,
    secondaryContainer: AppColors.gold, // seleção: SegmentedButton, NavigationBar, chips
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.goldText,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.textMuted,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.surface, // cartões brancos
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surface, // diálogos e menus brancos
    surfaceContainerHighest: AppColors.surfaceMuted,
    outline: AppColors.fieldBorder,
    outlineVariant: AppColors.border,
    error: AppColors.danger,
    onError: AppColors.surface,
  );
}

/// Espera que as letras da marca cheguem antes do primeiro ecrã (até [timeout]).
///
/// Na web (e na 1.ª abertura no Windows e no Android) o google_fonts vai buscá-las à internet
/// DEPOIS do primeiro desenho. Os botões de escolha medem os rótulos uma vez e guardam a medida:
/// medidos com a letra provisória (mais estreita), «14 dias» e «30 dias» partiam-se em duas
/// linhas no Dashboard (2026-12-03) e só se arranjavam ao mudar de período. Sem internet,
/// desiste ao fim do [timeout] e a app abre na mesma.
Future<void> preloadBrandFonts({Duration timeout = const Duration(seconds: 3)}) async {
  // pedir cada estilo é o que manda o google_fonts ir buscar o ficheiro
  for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
    GoogleFonts.manrope(fontWeight: weight);
    GoogleFonts.jetBrainsMono(fontWeight: weight);
  }
  GoogleFonts.poppins(fontWeight: FontWeight.w600);
  try {
    await GoogleFonts.pendingFonts().timeout(timeout);
  } catch (_) {
    // sem rede ou letra em falta: abre com a letra provisória (como antes)
  }
}

ThemeData buildTheme() {
  final scheme = buildColorScheme();
  final buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.medium);

  final base = ThemeData(
    colorScheme: scheme,
    extensions: const [AppStatusColors.brand],
    scaffoldBackgroundColor: AppColors.background,
    // as barras de cima no creme da página, sem a sombra cinzenta ao rolar
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    // cartões brancos com contorno, sem sombra
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.large,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.extraLarge),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: buttonShape)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.ink),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: buttonShape, foregroundColor: AppColors.ink),
    ),
    // seleção = dourado com texto escuro; o sinal que não é só cor é a letra mais forte
    // (o ✓ falta nos seletores onde não cabe)
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.gold,
        selectedForegroundColor: AppColors.ink,
        shape: buttonShape,
      ).copyWith(
        textStyle: WidgetStateProperty.resolveWith(
          // GoogleFonts e não TextStyle: este estilo SUBSTITUI o do tema; sem a família
          // caía na letra do sistema em vez da Manrope
          (states) => GoogleFonts.manrope(
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      selectedColor: AppColors.gold,
      checkmarkColor: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.medium),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.gold,
      surfaceTintColor: Colors.transparent,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.ink,
      foregroundColor: AppColors.onInk,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.large),
    ),
    inputDecorationTheme: InputDecorationTheme(
      // a etiqueta fica sempre por cima, esteja o campo vazio ou não
      floatingLabelBehavior: FloatingLabelBehavior.always,
      // fundo branco: o campo destaca-se mesmo dentro de zonas creme
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: AppRadius.medium),
      // borda bem visível (contraste ≥ 3:1 com o branco)
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.medium,
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      // no campo onde se está a escrever, a borda fica tinta e mais grossa
      // (o dourado não chega a 3:1 com o branco)
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.medium,
        borderSide: const BorderSide(color: AppColors.ink, width: 2),
      ),
      // a etiqueta ("Preço pago", "Cor"…) a escuro e mais forte
      labelStyle: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
      floatingLabelStyle: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
      // as ajudas por baixo podem ocupar até 3 linhas, em vez de serem cortadas
      helperMaxLines: 3,
      errorMaxLines: 3,
      isDense: true,
    ),
  );

  final manrope = GoogleFonts.manropeTextTheme(base.textTheme);
  // Poppins 600 (a letra do logotipo) nos títulos; Manrope no resto
  TextStyle? poppins(TextStyle? s) => GoogleFonts.poppins(textStyle: s, fontWeight: FontWeight.w600);

  final textTheme = manrope.copyWith(
    displayLarge: poppins(manrope.displayLarge),
    displayMedium: poppins(manrope.displayMedium),
    displaySmall: poppins(manrope.displaySmall),
    headlineLarge: poppins(manrope.headlineLarge),
    headlineMedium: poppins(manrope.headlineMedium),
    headlineSmall: poppins(manrope.headlineSmall),
    titleLarge: poppins(manrope.titleLarge),
    titleMedium: poppins(manrope.titleMedium),
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: base.appBarTheme.copyWith(titleTextStyle: textTheme.titleLarge?.copyWith(color: AppColors.ink)),
  );
}
