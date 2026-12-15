import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/business_art.dart';
import '../../../core/theme/business_experience.dart';
import '../../../core/theme/smartstock_mark.dart';
import '../../../models/business.dart';
import '../../../models/dashboard_summary.dart';
import '../../../services/inventory_service.dart';
import '../../inventory/screens/inventory_screen.dart';

class BusinessDashboard extends StatefulWidget {
  const BusinessDashboard({
    super.key,
    required this.business,
    required this.service,
    this.openInventory,
    this.openProduction,
    this.onInventoryAction,
    this.active = true,
  });

  final Business business;
  final InventoryService service;
  final Future<void> Function()? openInventory;
  final VoidCallback? openProduction;
  final ValueChanged<InventoryAction>? onInventoryAction;
  final bool active;

  @override
  State<BusinessDashboard> createState() => _BusinessDashboardState();
}

class _BusinessDashboardState extends State<BusinessDashboard> {
  late Future<DashboardSummary> _summary = _load();
  late Future<List<RecentMovement>> _recent = widget.service.getRecentMovements(
    widget.business.id,
  );

  Future<DashboardSummary> _load() =>
      widget.service.getDashboardSummary(widget.business.id);

  @override
  void didUpdateWidget(covariant BusinessDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _summary = _load();
      _recent = widget.service.getRecentMovements(widget.business.id);
    }
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _summary = next;
      _recent = widget.service.getRecentMovements(widget.business.id);
    });
    try {
      await next;
    } on Exception {
      // The FutureBuilder renders the retry state.
    }
  }

  String _money(num value) =>
      '${widget.business.currency} ${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final business = widget.business;
    final experience = BusinessExperience.forType(business.businessTypeId);
    final theme = Theme.of(context);
    final initials = business.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              const SmartStockMark(size: 22),
              const SizedBox(width: 8),
              const Text(
                'smartstock.',
                style: TextStyle(
                  color: brandGreen,
                  fontFamily: 'Space Grotesk',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Actualizar resumen',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(business.name, style: theme.textTheme.headlineSmall),
                    Text(
                      [experience.label, ?business.city].join(' · '),
                      style: const TextStyle(color: mutedInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: elevatedSurface,
                foregroundColor: sage,
                child: Text(initials),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FutureBuilder<DashboardSummary>(
            future: _summary,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator(
                  semanticsLabel: 'Cargando resumen',
                );
              }
              if (snapshot.hasError) {
                return ListTile(
                  title: const Text('No se pudo cargar el resumen.'),
                  trailing: TextButton(
                    onPressed: _refresh,
                    child: const Text('Reintentar'),
                  ),
                );
              }
              final data = snapshot.requireData;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  _InventoryHero(
                    value: _money(data.inventoryValue),
                    type: business.businessTypeId,
                  ),
                  _MetricPair(
                    first: _Metric(
                      Icons.shopping_cart_outlined,
                      'Ventas de hoy',
                      _money(data.salesTotal),
                      glacier,
                    ),
                    second: _Metric(
                      Icons.trending_up,
                      'Ganancia bruta',
                      _money(data.grossProfit),
                      brandGreen,
                    ),
                  ),
                  _MetricPair(
                    first: _Metric(
                      Icons.inventory_2_outlined,
                      'Productos activos',
                      '${data.activeProducts}',
                      sage,
                    ),
                    second: _Metric(
                      Icons.warning_amber_rounded,
                      'Stock bajo',
                      '${data.lowStock}',
                      warning,
                    ),
                  ),
                ],
              );
            },
          ),
          if (widget.openProduction case final open?) ...[
            const SizedBox(height: 16),
            Card(
              color: elevatedSurface,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SMART PRODUCTION',
                                style: TextStyle(
                                  color: brandGreen,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '¿Qué puedes fabricar?',
                                style: theme.textTheme.titleLarge,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 78,
                            height: 65,
                            child: BusinessArt(
                              type: business.businessTypeId,
                              variant: 'production',
                            ),
                          ),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: open,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Analizar inventario'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (widget.onInventoryAction case final run?) ...[
            const SizedBox(height: 16),
            Text('Acciones rápidas', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, box) {
                final width = (box.maxWidth - 24) / 4;
                return Wrap(
                  spacing: 8,
                  children: [
                    for (final (action, label, icon) in const [
                      (
                        InventoryAction.scan,
                        'Escanear',
                        Icons.document_scanner_outlined,
                      ),
                      (InventoryAction.create, 'Producto', Icons.add),
                      (InventoryAction.sale, 'Venta', Icons.north_east),
                      (InventoryAction.purchase, 'Compra', Icons.south_west),
                    ])
                      SizedBox(
                        width: width,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => run(action),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 3,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 5,
                                children: [
                                  Icon(icon, color: glacier, size: 19),
                                  Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          if (widget.openInventory case final open?)
            TextButton(
              onPressed: () async {
                await open();
                if (mounted) await _refresh();
              },
              child: const Text('Abrir inventario'),
            ),
          if (widget.onInventoryAction != null) ...[
            const SizedBox(height: 16),
            Text('Movimientos recientes', style: theme.textTheme.titleMedium),
            FutureBuilder<List<RecentMovement>>(
              future: _recent,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return const Text(
                    'No se pudieron consultar los movimientos.',
                  );
                }
                final recent = snapshot.requireData;
                if (recent.isEmpty) {
                  return const Text('Todavía no hay movimientos.');
                }
                final localizations = MaterialLocalizations.of(context);
                return Column(
                  children: [
                    for (final row in recent)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          row.movement.stockAfter >= row.movement.stockBefore
                              ? Icons.south_west
                              : Icons.north_east,
                          color: glacier,
                        ),
                        title: Text(row.productName),
                        subtitle: Text(
                          '${switch (row.movement.movementType) {
                            "sale" => "Venta",
                            "purchase" => "Compra",
                            "initial" => "Stock inicial",
                            _ => "Movimiento",
                          }} · ${localizations.formatShortDate(row.movement.createdAt.toLocal())} ${TimeOfDay.fromDateTime(row.movement.createdAt.toLocal()).format(context)}',
                        ),
                        trailing: Text(row.movement.quantity.toString()),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _InventoryHero extends StatelessWidget {
  const _InventoryHero({required this.value, required this.type});
  final String value;
  final String type;

  @override
  Widget build(BuildContext context) => Card(
    color: elevatedSurface,
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(
          child: Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: .43,
              heightFactor: 1,
              child: BusinessArt(type: type),
            ),
          ),
        ),
        FractionallySizedBox(
          widthFactor: .60,
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                const Text(
                  'VALOR DEL INVENTARIO',
                  style: TextStyle(
                    fontSize: 10,
                    color: sage,
                    letterSpacing: .7,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                const Text(
                  'Capital en existencias',
                  style: TextStyle(color: mutedInk, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MetricPair extends StatelessWidget {
  const _MetricPair({required this.first, required this.second});
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: first),
      const SizedBox(width: 8),
      Expanded(child: second),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.label, this.value, this.accent);
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Icon(icon, color: accent, size: 17),
          Text(label, style: const TextStyle(color: mutedInk, fontSize: 12)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: Theme.of(context).textTheme.titleLarge),
          ),
        ],
      ),
    ),
  );
}
