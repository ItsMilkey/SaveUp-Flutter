import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/money_input_formatter.dart';
import '../../../../core/money/money_json.dart';
import '../../domain/plan_mensual.dart';
import '../controllers/plan_mensual_controller.dart';

/// Registra un gasto imputado a una partida del plan.
///
/// Es el camino de "Pagar" de la lista de partidas: crea un `GASTO_GENERAL`
/// con `partidaId` (`POST /movimientos`) y el backend se encarga de la
/// categoría y de sumarlo al `real` de la partida. El monto viene precargado
/// con lo que falta para cubrir el plan, pero se puede editar para registrar
/// pagos parciales (por ejemplo, varias visitas al supermercado).
class PartidaPagoDialog extends ConsumerStatefulWidget {
  const PartidaPagoDialog({super.key, required this.partida});

  final PartidaPlan partida;

  static Future<bool?> show(
    BuildContext context, {
    required PartidaPlan partida,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PartidaPagoDialog(partida: partida),
    );
  }

  @override
  ConsumerState<PartidaPagoDialog> createState() => _PartidaPagoDialogState();
}

class _PartidaPagoDialogState extends ConsumerState<PartidaPagoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _monto;
  late final TextEditingController _descripcion;
  bool _enviando = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _monto = TextEditingController(text: _montoInicial(widget.partida));
    _descripcion = TextEditingController(text: widget.partida.nombre);
  }

  @override
  void dispose() {
    _monto.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PartidaPlan partida = widget.partida;
    final Decimal? monto = _validarMonto(_monto.text) == null
        ? Money.parseUserInput(_monto.text)
        : null;
    final Decimal? restante = monto == null ? null : partida.diferencia - monto;
    return PopScope(
      canPop: !_enviando,
      child: NeoDialog(
        title: 'Pagar ${partida.nombre}',
        titleAction: MenuAnchor(
          consumeOutsideTap: true,
          builder: (_, MenuController menu, _) => NeoIconButton(
            icon: Icons.info_outline,
            tooltip: 'Información sobre el pago',
            variant: NeoIconButtonVariant.ghost,
            onPressed: _enviando ? null : menu.open,
          ),
          menuChildren: const <Widget>[
            SizedBox(
              width: 256,
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Al registrar un pago parcial o total de este plan, '
                  'se verá reflejado en tus movimientos y saldo.',
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          NeoButton(
            label: 'Cancelar',
            variant: NeoButtonVariant.secondary,
            onPressed: _enviando
                ? null
                : () => Navigator.of(context).pop(false),
          ),
          NeoButton(
            label: 'Pagar',
            loading: _enviando,
            onPressed: _enviando ? null : _submit,
          ),
        ],
        child: Flexible(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  NeoInput(
                    controller: _monto,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: _validarMonto,
                    onChanged: (_) => setState(() {}),
                    enabled: !_enviando,
                    label: 'Monto',
                    prefixIcon: Icons.attach_money,
                    inputFormatters: moneyInputFormatters,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  NeoInput(
                    controller: _descripcion,
                    enabled: !_enviando,
                    validator: (String? value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Escribe una descripción.'
                        : null,
                    label: 'Descripción',
                    prefixIcon: Icons.notes,
                  ),
                  if (restante != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        restante < Decimal.zero
                            ? 'Te pasarás por ${Money.formatClp(restante.abs())} '
                                  'luego de este movimiento.'
                            : 'Te quedarán ${Money.formatClp(restante)} '
                                  'luego de este movimiento.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: NeoErrorBand(message: failureMessage(_error!)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String? _validarMonto(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Ingresa el monto.';
    }
    try {
      final Decimal monto = Money.parseUserInput(text);
      if (monto <= Decimal.zero) {
        return 'Debe ser mayor que cero.';
      }
      return validateMoneyForJson(monto);
    } on FormatException {
      return 'Monto inválido.';
    }
  }

  Future<void> _submit() async {
    if (_enviando || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    final AppFailure? failure = await ref
        .read(planMensualProvider.notifier)
        .registrarGastoPartida(
          partidaId: widget.partida.id,
          monto: Money.parseUserInput(_monto.text),
          descripcion: _descripcion.text.trim(),
        );
    if (!mounted) {
      return;
    }
    if (failure != null) {
      setState(() {
        _enviando = false;
        _error = failure;
      });
      return;
    }
    NeoSnackbar.show(
      context,
      'Gasto registrado en Movimientos.',
      tone: NeoSnackbarTone.success,
    );
    Navigator.of(context).pop(true);
  }

  /// Lo que falta para cubrir el plan; si ya está cubierto, el plan completo.
  static String _montoInicial(PartidaPlan partida) {
    final Decimal restante = partida.montoPlanificado - partida.real;
    final Decimal inicial = restante > Decimal.zero
        ? restante
        : partida.montoPlanificado;
    if (inicial <= Decimal.zero) {
      return '';
    }
    return MoneyInputFormatter.format(inicial);
  }
}
