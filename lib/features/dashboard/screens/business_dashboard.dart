import 'package:material_ui/material_ui.dart';

import '../../../models/business.dart';
import '../../../models/dashboard_summary.dart';
import '../../../services/inventory_service.dart';

class BusinessDashboard extends StatefulWidget {
  const BusinessDashboard({
    super.key,
    required this.business,
    required this.service,
    required this.openInventory,
    this.openSuppliers,
  });

  final Business business;
  final InventoryService service;
  final Future<void> Function() openInventory;
  final VoidCallback? openSuppliers;

  @override
  State<BusinessDashboard> createState() => _BusinessDashboardState();
}

class _BusinessDashboardState extends State<BusinessDashboard> {
  late Future<DashboardSummary> _summary = _load();

  Future<DashboardSummary> _load() =>
      widget.service.getDashboardSummary(widget.business.id);

  void _refresh() {
    final summary = _load();
    setState(() {
      _summary = summary;
    });
  }

  String _money(num value) =>
      '${widget.business.currency} ${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Resumen del negocio',
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: _refresh,
              tooltip: 'Actualizar resumen',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        FutureBuilder<DashboardSummary>(
          future: _summary,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando resumen',
                ),
              );
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('No se pudo cargar el resumen.'),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Volver a intentar'),
                  ),
                ],
              );
            }
            final data = snapshot.requireData;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Metric(
                  label: 'Valor del inventario',
                  value: _money(data.inventoryValue),
                ),
                _Metric(
                  label: 'Productos activos',
                  value: '${data.activeProducts}',
                ),
                _Metric(
                  label: 'Stock bajo o agotado',
                  value: '${data.lowStock}',
                ),
                const SizedBox(height: 12),
                Text('Ventas de hoy', style: theme.textTheme.titleMedium),
                _Metric(
                  label: 'Ventas registradas',
                  value: '${data.salesCount}',
                ),
                _Metric(label: 'Ingresos', value: _money(data.salesTotal)),
                _Metric(
                  label: 'Ganancia bruta',
                  value: _money(data.grossProfit),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            await widget.openInventory();
            if (mounted) _refresh();
          },
          icon: const Icon(Icons.inventory_2_outlined),
          label: const Text('Abrir inventario'),
        ),
        if (widget.openSuppliers case final openSuppliers?) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: openSuppliers,
            icon: const Icon(Icons.local_shipping_outlined),
            label: const Text('Abastecimiento'),
          ),
        ],
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    trailing: Text(value, style: Theme.of(context).textTheme.titleSmall),
  );
}
