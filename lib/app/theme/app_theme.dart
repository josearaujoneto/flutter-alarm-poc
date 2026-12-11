import 'package:material_ui/material_ui.dart';

/// Tokens visuais extraidos dos mockups de referencia
/// (`tela-1-modelo/TesteAlarme.dc.html` e
/// `tela-2-modelo/ResultadoTeste.dc.html`).
///
/// Os valores aqui sao a fonte unica de verdade do visual: nenhuma cor ou
/// medida deve ser escrita solta dentro de um widget.
abstract final class AppColors {
  /// Fundo de todas as telas.
  static const background = Color(0xFFF6F7F8);

  /// Superficie dos cartoes.
  static const surface = Color(0xFFFFFFFF);

  /// Acento da marca (teal). Botao primario, destaques, cartao da contagem.
  static const accent = Color(0xFF0F766E);

  /// Acento escurecido, para estado pressionado e links visitados.
  static const accentDark = Color(0xFF115E59);

  /// Texto sobre fundo de acento suave.
  static const accentText = Color(0xFF0F5C55);

  /// Fundo suave do acento: chip e botao selecionados.
  static const accentSoft = Color(0xFFE6F4F1);

  /// Texto principal.
  static const textPrimary = Color(0xFF1A1D21);

  /// Texto secundario: legendas, notas, rotulos de campo.
  static const textSecondary = Color(0xFF5B6470);

  /// Borda dos cartoes.
  static const border = Color(0xFFE6E8EB);

  /// Borda de controles interativos nao selecionados.
  static const borderStrong = Color(0xFFD4D8DD);

  /// Linha divisoria interna dos cartoes.
  static const divider = Color(0xFFEEF0F2);

  /// Trilho do seletor segmentado.
  static const track = Color(0xFFE6E8EB);

  // --- Resultados dos testes -------------------------------------------
  // Verde reaproveita o acento: "tocou na hora".

  /// Ambar: "atrasou".
  static const warning = Color(0xFFF59E0B);
  static const warningSoft = Color(0xFFFFFBEB);
  static const warningText = Color(0xFF92400E);

  /// Ambar escuro, usado no traco de icones de alerta.
  static const warningIcon = Color(0xFFB45309);

  /// Vermelho: "nao tocou".
  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFEF2F2);
  static const dangerText = Color(0xFF991B1B);
}

/// Raios de canto usados nos mockups.
abstract final class AppRadius {
  /// Botao interno do seletor segmentado.
  static const small = 8.0;

  /// Botoes e campos.
  static const medium = 10.0;

  /// Cartoes do historico.
  static const large = 12.0;

  /// Cartoes principais e botao de acao.
  static const card = 14.0;

  /// Cartao da contagem regressiva.
  static const xlarge = 16.0;

  /// Chips: metade da altura (34px), produzindo a forma de pilula.
  static const pill = 17.0;
}

/// Espacamentos recorrentes.
abstract final class AppSpacing {
  /// Margem lateral das telas.
  static const screenHorizontal = 20.0;

  /// Respiro acima do titulo, abaixo da status bar.
  static const screenTop = 56.0;

  /// Respiro abaixo do botao de acao, acima da barra de gestos.
  static const screenBottom = 28.0;

  static const xs = 6.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 14.0;
}

/// Alturas fixas de controles, conforme os mockups.
abstract final class AppSizes {
  static const chipHeight = 34.0;
  static const segmentHeight = 36.0;
  static const smallButtonHeight = 36.0;
  static const choiceHeight = 38.0;
  static const answerButtonHeight = 44.0;
  static const footerButtonHeight = 48.0;
  static const primaryButtonHeight = 52.0;
}

/// Tipografia.
///
/// A Inter empacotada e uma fonte *variavel*: no Flutter, `fontWeight`
/// sozinho nao move o eixo `wght` dela. Por isso cada estilo declara
/// tambem `fontVariations`. Definir os dois mantem o peso correto mesmo
/// se a fonte cair para um fallback do sistema.
abstract final class AppText {
  static const _family = 'Inter';

  static TextStyle _style({
    required double size,
    required int weight,
    Color color = AppColors.textPrimary,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: _family,
      fontSize: size,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontWeight: FontWeight.values[(weight ~/ 100) - 1],
      fontVariations: [FontVariation.weight(weight.toDouble())],
    );
  }

  /// "ETAPA 0 · PROVA DE CONCEITO" e os rotulos "1 · PERMISSOES".
  /// letterSpacing 0.06em sobre 12px = 0.72.
  static final eyebrow = _style(
    size: 12,
    weight: 600,
    color: AppColors.textSecondary,
    letterSpacing: 0.72,
  );

  /// Mesma forma do eyebrow, na cor de acento.
  static final eyebrowAccent = _style(
    size: 12,
    weight: 600,
    color: AppColors.accent,
    letterSpacing: 0.72,
  );

  /// Titulo da tela 0a. letterSpacing -0.02em sobre 26px = -0.52.
  static final title = _style(size: 26, weight: 700, letterSpacing: -0.52);

  /// Titulo da tela 0b (menor, ao lado do botao voltar).
  static final titleSmall = _style(size: 22, weight: 700, letterSpacing: -0.44);

  /// Contagem regressiva. -0.03em sobre 48px = -1.44.
  static final countdown = _style(
    size: 48,
    weight: 700,
    color: AppColors.surface,
    letterSpacing: -1.44,
    height: 1,
  );

  /// Texto corrido de apoio, com entrelinha 1.45.
  static final body = _style(
    size: 13,
    weight: 400,
    color: AppColors.textSecondary,
    height: 1.45,
  );

  /// Titulo de cartao ("Quando voltar: o alarme tocou?").
  static final cardTitle = _style(size: 15, weight: 700);

  /// Nome de permissao, linha do historico.
  static final itemTitle = _style(size: 14, weight: 600);

  /// Legenda sob o titulo de um item, rotulo de campo.
  static final caption = _style(
    size: 12,
    weight: 400,
    color: AppColors.textSecondary,
  );

  /// Rotulo de chip e de botao pequeno.
  static final labelSmall = _style(size: 12, weight: 600);

  /// Rotulo de botao padrao.
  static final label = _style(size: 13, weight: 600);

  /// Rotulo de botao de resposta e do rodape.
  static final labelMedium = _style(size: 14, weight: 600);

  /// Rotulo do botao de acao principal.
  static final labelLarge = _style(
    size: 16,
    weight: 600,
    color: AppColors.surface,
  );
}

/// Monta o [ThemeData] do app a partir dos tokens acima.
abstract final class AppTheme {
  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
      textTheme: TextTheme(
        titleLarge: AppText.title,
        titleMedium: AppText.cardTitle,
        bodyMedium: AppText.body,
        labelLarge: AppText.label,
      ),
    );
  }
}
