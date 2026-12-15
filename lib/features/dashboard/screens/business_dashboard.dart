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
    this.openProduction,
  });

  final Business business;
  final InventoryService service;
  final Future<void> Function() openInventory;
  final VoidCallback? openSuppliers;
  final VoidCallback? openProduction;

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
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Valor del inventario',
                  value: _money(data.inventoryValue),
                  featured: true,
                ),
                const SizedBox(height: 10),
                _MetricPair(
                  first: _Metric(
                    icon: Icons.inventory_2_outlined,
                    label: 'Productos activos',
                    value: '${data.activeProducts}',
                  ),
                  second: _Metric(
                    icon: Icons.warning_amber_rounded,
                    label: 'Stock bajo o agotado',
                    value: '${data.lowStock}',
                  ),
                ),
                const SizedBox(height: 12),
                Text('Ventas de hoy', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                _MetricPair(
                  first: _Metric(
                    icon: Icons.payments_outlined,
                    label: 'Ingresos',
                    value: _money(data.salesTotal),
                  ),
                  second: _Metric(
                    icon: Icons.trending_up,
                    label: 'Ganancia bruta',
                    value: _money(data.grossProfit),
                  ),
                ),
                const SizedBox(height: 10),
                Text('${data.salesCount} ventas registradas'),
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
        if (widget.openProduction case final openProduction?) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: openProduction,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Ideas de producción'),
          ),
        ],
      ],
    );
  }
}

class _MetricPair extends StatelessWidget {
  const _MetricPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 290
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [first, second],
          )
        : Row(
            children: [
              Expanded(child: first),
              const SizedBox(width: 10),
              Expanded(child: second),
            ],
          ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.value,
    this.featured = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: featured ? theme.colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 20),
            const SizedBox(height: 6),
            Text(label),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: featured
                    ? theme.textTheme.headlineSmall
                    : theme.textTheme.titleLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
