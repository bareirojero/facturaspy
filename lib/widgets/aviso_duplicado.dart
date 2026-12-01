import 'package:flutter/material.dart';
import '../models/factura.dart';
import '../utils/formatters.dart';

enum AccionDuplicado { descartar, verExistente, corregir }

String _describir(Factura f) {
  final nombre = f.razonSocial.isNotEmpty ? f.razonSocial : 'RUC ${f.rucEmisor}';
  final estado = f.estado == EstadoFactura.revisada ? '' : ' (todavía por revisar)';
  return 'N° ${f.numeroFactura} de $nombre, del '
      '${AppFormatters.formatFechaCorta(f.fecha)} por '
      '${AppFormatters.formatGuaranies(f.total)}$estado';
}

/// Diálogo al intentar guardar una factura que ya está cargada.
Future<AccionDuplicado?> mostrarDialogoDuplicado(
  BuildContext context, {
  required Factura existente,
  required bool puedeDescartar,
}) {
  return showDialog<AccionDuplicado>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.content_copy, color: Theme.of(ctx).colorScheme.error),
      title: const Text('Factura repetida'),
      content: Text(
        'Ya tenés cargada esta factura:\n\n${_describir(existente)}.\n\n'
        'No se puede guardar dos veces la misma factura (mismo RUC y número). '
        'Si te equivocaste en algún dato, corregilo.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, AccionDuplicado.corregir),
          child: const Text('Corregir datos'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, AccionDuplicado.verExistente),
          child: const Text('Ver la existente'),
        ),
        if (puedeDescartar)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, AccionDuplicado.descartar),
            child: const Text('Descartar esta'),
          ),
      ],
    ),
  );
}

/// Aviso fijo arriba del formulario cuando la factura está repetida.
class AvisoDuplicado extends StatelessWidget {
  final Factura existente;
  final VoidCallback onVer;
  final VoidCallback? onDescartar;

  const AvisoDuplicado({
    super.key,
    required this.existente,
    required this.onVer,
    this.onDescartar,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.content_copy, color: scheme.onErrorContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Factura repetida. Ya tenés cargada la ${_describir(existente)}.',
                  style: TextStyle(color: scheme.onErrorContainer, fontSize: 13),
                ),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            children: [
              TextButton(onPressed: onVer, child: const Text('Ver la existente')),
              if (onDescartar != null)
                TextButton(
                  onPressed: onDescartar,
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  child: const Text('Descartar esta'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
