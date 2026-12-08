import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saveup_app/core/design_system/design_system.dart';

import '../../support/load_app_fonts.dart';

Widget _wrap(Widget child, {ThemeData? theme, TextScaler? textScaler}) {
  return MaterialApp(
    theme: theme ?? SaveUpTheme.light(),
    home: Scaffold(
      body: Center(
        child: MediaQuery(
          data: MediaQueryData(textScaler: textScaler ?? TextScaler.noScaling),
          child: SingleChildScrollView(child: child),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  test('el tema claro y oscuro exponen tokens y sombras duras', () {
    final ThemeData light = SaveUpTheme.light();
    expect(light.colorScheme.primary, AppColors.yellow);
    expect(light.colorScheme.onPrimary, AppColors.ink);
    expect(light.scaffoldBackgroundColor, AppColors.canvas);
    expect(light.extension<SaveUpColors>(), isNotNull);
    expect(light.extension<SaveUpShadows>(), isNotNull);
    expect(light.extension<SaveUpShadows>()!.md.single.blurRadius, 0);
    expect(light.textTheme.bodyMedium!.fontFamily, AppTypography.bodyFamily);
    expect(light.textTheme.displaySmall!.fontFamily, AppTypography.displayFamily);

    final ThemeData dark = SaveUpTheme.dark();
    expect(dark.scaffoldBackgroundColor, AppColors.darkCanvas);
    expect(dark.colorScheme.primary, AppColors.yellow);
    expect(dark.textTheme.bodyMedium!.color, AppColors.darkText);
  });

  testWidgets('NeoButton ejecuta, se deshabilita y muestra loading', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      _wrap(
        NeoButton(
          label: 'Guardar',
          onPressed: () => taps += 1,
        ),
      ),
    );
    await tester.tap(find.text('Guardar'));
    expect(taps, 1);

    await tester.pumpWidget(
      _wrap(const NeoButton(label: 'Deshabilitado', onPressed: null)),
    );
    await tester.tap(find.text('Deshabilitado'));
    expect(taps, 1);

    await tester.pumpWidget(
      _wrap(
        const NeoButton(
          label: 'Cargando',
          loading: true,
          onPressed: null,
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('NeoInput muestra label, helper y error', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const NeoInput(
          label: 'Monto',
          hint: '0',
          helper: 'Máximo 2 decimales.',
          error: 'Monto inválido.',
        ),
      ),
    );

    expect(find.text('Monto'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Monto inválido.'), findsOneWidget);
  });

  testWidgets('NeoInput admite icono sufijo y error multilínea', (
    WidgetTester tester,
  ) async {
    bool suffixTapped = false;
    await tester.pumpWidget(
      _wrap(
        NeoInput(
          label: 'Contraseña',
          obscureText: true,
          errorMaxLines: 3,
          error: 'La contraseña no cumple la política.',
          suffixIcon: IconButton(
            icon: const Icon(Icons.visibility),
            onPressed: () => suffixTapped = true,
          ),
        ),
      ),
    );

    expect(find.text('La contraseña no cumple la política.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility));
    expect(suffixTapped, isTrue);
  });

  testWidgets('NeoErrorBand muestra el detalle inline', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const NeoErrorBand(message: 'Datos inválidos.')),
    );

    expect(find.text('Datos inválidos.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('NeoStat y NeoListItem aceptan fondo de color', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            NeoStat(
              label: 'Ingresos',
              color: AppColors.cyan,
              value: Text(r'$100'),
            ),
            SizedBox(height: 16),
            NeoListItem(
              title: 'Viaje',
              subtitle: '60 %',
              color: AppColors.lavender,
            ),
          ],
        ),
      ),
    );

    expect(find.text('INGRESOS'), findsOneWidget);
    expect(find.text(r'$100'), findsOneWidget);
    expect(find.text('Viaje'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('NeoBadge y NeoProgress renderizan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            NeoBadge(label: 'Cerca del plan', color: AppColors.cyan),
            SizedBox(height: 16),
            NeoProgress(value: 0.75, label: 'Ahorro'),
          ],
        ),
      ),
    );

    expect(find.text('Cerca del plan'), findsOneWidget);
    expect(find.text('Ahorro'), findsOneWidget);
    final LinearProgressIndicator progress = tester.widget(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, 0.75);
  });

  testWidgets(
    'NeoProgress aplica tono, porcentaje a la derecha y color explícito',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              NeoProgress(
                value: 0.62,
                tone: NeoProgressTone.bajo,
                label: 'Bajo',
                trailingLabel: '62 % gastado',
              ),
              NeoProgress(
                value: 0.91,
                tone: NeoProgressTone.cerca,
                label: 'Cerca',
                trailingLabel: '91 % gastado',
              ),
              NeoProgress(
                value: 1.12,
                tone: NeoProgressTone.sobre,
                label: 'Sobre',
                trailingLabel: '112 % gastado',
              ),
              NeoProgress(
                value: 0.5,
                color: AppColors.cyan,
                tone: NeoProgressTone.sobre,
              ),
            ],
          ),
        ),
      );

      expect(find.text('62 % gastado'), findsOneWidget);
      expect(find.text('91 % gastado'), findsOneWidget);
      expect(find.text('112 % gastado'), findsOneWidget);

      final Finder bars = find.byType(LinearProgressIndicator);
      expect(
        tester.widget<LinearProgressIndicator>(bars.at(0)).color,
        AppColors.green,
      );
      expect(
        tester.widget<LinearProgressIndicator>(bars.at(1)).color,
        AppColors.orange,
      );
      expect(
        tester.widget<LinearProgressIndicator>(bars.at(2)).color,
        AppColors.danger,
      );
      // El color explícito gana sobre el tono y el valor se recorta a 0..1.
      expect(
        tester.widget<LinearProgressIndicator>(bars.at(3)).color,
        AppColors.cyan,
      );
      expect(tester.widget<LinearProgressIndicator>(bars.at(3)).value, 0.5);
      expect(tester.widget<LinearProgressIndicator>(bars.at(2)).value, 1);
    },
  );

  testWidgets('NeoStatCard muestra icono, etiqueta, valor y barra', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      _wrap(
        NeoStatCard(
          label: 'Meta de ahorro',
          icon: Icons.savings_outlined,
          accent: AppColors.green,
          value: const Text('Viaje a Japón'),
          progress: const NeoProgress(value: 0.72, trailingLabel: '72 %'),
          onTap: () => taps += 1,
        ),
      ),
    );

    expect(find.text('META DE AHORRO'), findsOneWidget);
    expect(find.text('Viaje a Japón'), findsOneWidget);
    expect(find.byIcon(Icons.savings_outlined), findsOneWidget);
    expect(find.text('72 %'), findsOneWidget);
    expect(find.byType(NeoProgress), findsOneWidget);

    await tester.tap(find.text('Viaje a Japón'));
    expect(taps, 1);
  });

  testWidgets('NeoFilterChip alterna activo y ejecuta quitar', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    int removes = 0;
    await tester.pumpWidget(
      _wrap(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            NeoFilterChip(
              label: 'Categoría',
              icon: Icons.category_outlined,
              onTap: () => taps += 1,
            ),
            const SizedBox(width: 8),
            NeoFilterChip(
              label: 'Este mes',
              selected: true,
              onTap: () {},
              onRemove: () => removes += 1,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Categoría'), findsOneWidget);
    expect(find.text('Este mes'), findsOneWidget);

    final Finder surfaces = find.byType(NeoSurface);
    expect(
      tester.widget<NeoSurface>(surfaces.at(0)).color,
      SaveUpColors.light.surface,
    );
    expect(
      tester.widget<NeoSurface>(surfaces.at(1)).color,
      SaveUpColors.light.primary,
    );

    await tester.tap(find.text('Categoría'));
    expect(taps, 1);

    await tester.tap(find.byTooltip('Quitar filtro'));
    expect(removes, 1);
    expect(taps, 1);
  });

  testWidgets('NeoFilterChip no desborda con etiqueta larga a escala 2', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: SaveUpTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Wrap(
              children: <Widget>[
                NeoFilterChip(
                  label: 'Alimentación y categorías largas',
                  icon: Icons.category_outlined,
                  onTap: () {},
                  onRemove: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Alimentación y categorías largas'), findsOneWidget);
  });

  testWidgets('NeoNotificationButton muestra el conteo y ejecuta', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      _wrap(
        NeoNotificationButton(onPressed: () => taps += 1, count: 3),
      ),
    );

    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byTooltip('Notificaciones, 3 sin leer'));
    expect(taps, 1);

    await tester.pumpWidget(
      _wrap(const NeoNotificationButton(onPressed: _noop)),
    );
    expect(find.byType(NeoBadge), findsNothing);

    await tester.pumpWidget(
      _wrap(const NeoNotificationButton(onPressed: _noop, count: 128)),
    );
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('los componentes nuevos se renderizan en los tres temas a 2.0', (
    WidgetTester tester,
  ) async {
    for (final ThemeData theme in <ThemeData>[
      SaveUpTheme.light(),
      SaveUpTheme.dark(),
      SaveUpTheme.bold(),
    ]) {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              NeoStatCard(
                label: 'Resumen',
                icon: Icons.insights_outlined,
                value: const Text('42'),
                progress: const NeoProgress(
                  value: 0.72,
                  tone: NeoProgressTone.cerca,
                  trailingLabel: '72 %',
                ),
              ),
              const SizedBox(height: 8),
              const NeoFilterChip(label: 'Filtro', selected: true),
              const SizedBox(height: 8),
              const NeoNotificationButton(onPressed: _noop, count: 2),
            ],
          ),
          theme: theme,
          textScaler: const TextScaler.linear(2),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('las tarjetas respetan las densidades', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            NeoCard(density: AppDensity.hero, child: Text('Hero')),
            NeoCard(density: AppDensity.section, child: Text('Section')),
            NeoCard(density: AppDensity.list, child: Text('List')),
            NeoCard(density: AppDensity.table, child: Text('Table')),
          ],
        ),
      ),
    );

    expect(find.text('Hero'), findsOneWidget);
    expect(find.text('Section'), findsOneWidget);
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Table'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('soporta text scaling 2.0 sin overflow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const NeoCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('Saldo disponible'),
              Text(r'$1.234.567'),
              NeoBadge(label: 'Necesidad'),
            ],
          ),
        ),
        textScaler: const TextScaler.linear(2),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Saldo disponible'), findsOneWidget);
  });

  testWidgets('los átomos se renderizan en modo oscuro', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const NeoCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('Modo oscuro'),
              NeoBadge(label: 'Necesidad'),
              NeoProgress(value: 0.4),
            ],
          ),
        ),
        theme: SaveUpTheme.dark(),
      ),
    );

    expect(find.text('Modo oscuro'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('R-1: onAccentSurface es tinta en los tres temas', () {
    expect(SaveUpColors.light.onAccentSurface, AppColors.ink);
    expect(SaveUpColors.dark.onAccentSurface, AppColors.ink);
    expect(SaveUpColors.bold.onAccentSurface, AppColors.ink);
    // `ink` sí cambia con el brillo: por eso no sirve sobre acentos fijos.
    expect(SaveUpColors.dark.ink, AppColors.darkText);
  });

  testWidgets('R-1: el foreground de una superficie se deduce por contraste', (
    WidgetTester tester,
  ) async {    // El color efectivo llega por DefaultTextStyle, no por Text.style.
    Color? colorDeTexto(String texto) {
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
        find.text(texto),
      );
      return paragraph.text.style?.color;
    }

    // Superficie de acento clara en tema oscuro -> tinta, no texto claro.
    await tester.pumpWidget(
      _wrap(
        const NeoSurface(color: AppColors.cyan, child: Text('acento')),
        theme: SaveUpTheme.dark(),
      ),
    );
    expect(colorDeTexto('acento'), AppColors.ink);

    // Superficie oscura en tema oscuro -> texto claro del tema.
    await tester.pumpWidget(
      _wrap(
        const NeoSurface(
          color: AppColors.darkSurfaceAlt,
          child: Text('profunda'),
        ),
        theme: SaveUpTheme.dark(),
      ),
    );
    expect(colorDeTexto('profunda'), AppColors.darkText);
  });

  test('R-4: etiquetas con tracking y cifras tabulares', () {
    final TextTheme theme = SaveUpTheme.light().textTheme;
    expect(theme.labelMedium!.letterSpacing, 0.5);
    expect(theme.labelSmall!.letterSpacing, 0.5);
    expect(theme.labelMedium!.fontWeight, FontWeight.w600);

    expect(
      AppTypography.display().fontFeatures,
      contains(AppTypography.tabularFigures.first),
    );
    expect(AppTypography.text(numeric: true).fontFeatures, isNotNull);
    expect(AppTypography.text().fontFeatures, isNull);
    expect(
      AppTypography.label(color: AppColors.ink).letterSpacing,
      0.5,
    );
  });

  testWidgets('el movimiento se anula cuando el sistema pide reducir motion', (
    WidgetTester tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (BuildContext context) {
            ctx = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(AppMotion.respect(ctx, AppMotion.fast), Duration.zero);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Builder(
          builder: (BuildContext context) {
            ctx = context;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(AppMotion.respect(ctx, AppMotion.fast), AppMotion.fast);
  });
}

void _noop() {}

