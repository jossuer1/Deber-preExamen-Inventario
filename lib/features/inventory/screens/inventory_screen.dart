import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/brand_panel.dart';
import '../../../models/business.dart';
import '../../../models/category.dart';
import '../../../models/inventory_movement.dart';
import '../../../models/product.dart';
import '../../../services/ai_service.dart';
import '../../../services/camera_service.dart';
import '../../../services/inventory_service.dart';
import '../../auth/auth_viewmodel.dart';
import '../../scanner/screens/product_scanner_dialog.dart';
import '../stock_status.dart';
import 'inventory_entry_dialog.dart';

typedef _Inventory = ({List<Category> categories, List<Product> products});

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    super.key,
    required this.business,
    required this.service,
  });

  final Business business;
  final InventoryService service;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late Future<_Inventory> _inventory = _loadInventory();
  Future<List<InventoryMovement>>? _history;
  String? _productId;

  Future<_Inventory> _loadInventory() async {
    final businessId = widget.business.id;
    final (categories, products) = await (
      widget.service.getCategories(businessId),
      widget.service.getProducts(businessId),
    ).wait;
    return (categories: categories, products: products);
  }

  void _refresh() => setState(() {
    _inventory = _loadInventory();
    _history = null;
  });

  void _openProduct(Product product) => setState(() {
    _productId = product.id;
    _history = null;
  });

  void _closeProduct() => setState(() {
    _productId = null;
    _history = null;
  });

  Future<void> _openEntry(InventoryEntryDialog dialog) async {
    final refresh = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => dialog,
    );
    if (refresh == true && mounted) _refresh();
  }

  Future<void> _openScanner(List<Category> categories, AIService ai) async {
    final suggestion = await showDialog<ProductSuggestion>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductScannerDialog(camera: CameraService(), ai: ai),
    );
    if (!mounted || suggestion == null) return;
    if (context.read<AuthViewModel>().user?.id != widget.business.ownerId) {
      return;
    }
    await _openEntry(
      InventoryEntryDialog.product(
        service: widget.service,
        categories: categories,
        suggestion: suggestion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn =
        context.watch<AuthViewModel>().user?.id == widget.business.ownerId;
    if (!signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Inventario')),
        body: const Center(
          child: Text('Vuelve a iniciar sesión para continuar.'),
        ),
      );
    }
    return PopScope(
      canPop: _productId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _productId != null) _closeProduct();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _productId == null ? 'Inventario' : 'Detalle del producto',
          ),
          leading: _productId == null
              ? null
              : BackButton(onPressed: _closeProduct),
          actions: [
            IconButton(
              onPressed: _refresh,
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: FutureBuilder<_Inventory>(
              future: _inventory,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando inventario',
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return _LoadError(
                    message: 'No se pudo cargar el inventario.',
                    onRetry: _refresh,
                  );
                }
                final data = snapshot.requireData;
                if (_productId case final id?) {
                  final product = data.products
                      .where((product) => product.id == id)
                      .firstOrNull;
                  if (product == null) {
                    return _LoadError(
                      message: 'El producto ya no está disponible.',
                      onRetry: _closeProduct,
                      action: 'Volver al inventario',
                    );
                  }
                  return _productDetail(product);
                }
                return _productList(data);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _productList(_Inventory data) {
    final ai = context.read<AIService?>();
    final categoryNames = {
      for (final category in data.categories) category.id: category.name,
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              BrandPanel(
                title: widget.business.name,
                subtitle: '${data.products.length} productos activos',
                icon: Icons.inventory_2_outlined,
              ),
              FilledButton.icon(
                onPressed: data.categories.isEmpty
                    ? null
                    : () => _openEntry(
                        InventoryEntryDialog.product(
                          service: widget.service,
                          categories: data.categories,
                        ),
                      ),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo producto'),
              ),
            ],
          ),
        ),
        if (ai != null && data.categories.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _openScanner(data.categories, ai),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Reconocer con foto'),
              ),
            ),
          ),
        if (data.products.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  data.categories.isEmpty
                      ? 'El negocio necesita una categoría para registrar productos.'
                      : 'Todavía no tienes productos registrados.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: data.products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final product = data.products[index];
                return Card(
                  child: ListTile(
                    leading: Icon(
                      product.stockStatus == StockStatus.sufficient
                          ? Icons.inventory_2_outlined
                          : Icons.warning_amber_rounded,
                      color: product.stockStatus == StockStatus.sufficient
                          ? Theme.of(context).colorScheme.primary
                          : const Color(0xFF96540B),
                    ),
                    title: Text(product.name),
                    subtitle: Text(
                      [
                        ?categoryNames[product.categoryId],
                        _statusLabel(product.stockStatus),
                      ].join(' · '),
                    ),
                    trailing: Text('${product.stock} ${product.unit}'),
                    onTap: () => _openProduct(product),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _productDetail(Product product) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        BrandPanel(
          title: product.name,
          subtitle:
              '${product.stock} ${product.unit} · ${_statusLabel(product.stockStatus)}',
          icon: Icons.inventory_2_outlined,
        ),
        const SizedBox(height: 16),
        Text('Stock mínimo: ${product.minStock} ${product.unit}'),
        Text(
          'Costo promedio: ${widget.business.currency} ${product.averageCost.toStringAsFixed(4)}',
        ),
        if (product.salePrice case final price?)
          Text(
            'Precio de venta: ${widget.business.currency} ${price.toStringAsFixed(4)}',
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: () => _openEntry(
                InventoryEntryDialog.movement(
                  service: widget.service,
                  product: product,
                  isSale: false,
                ),
              ),
              child: const Text('Registrar compra'),
            ),
            OutlinedButton(
              onPressed: product.stock == 0
                  ? null
                  : () => _openEntry(
                      InventoryEntryDialog.movement(
                        service: widget.service,
                        product: product,
                        isSale: true,
                      ),
                    ),
              child: const Text('Registrar venta'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Movimientos recientes', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        FutureBuilder<List<InventoryMovement>>(
          future: _history ??= widget.service.getMovements(
            widget.business.id,
            product.id,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando movimientos',
                ),
              );
            }
            if (snapshot.hasError) {
              return _LoadError(
                message: 'No se pudieron cargar los movimientos.',
                onRetry: () => _openProduct(product),
              );
            }
            final movements = snapshot.requireData;
            if (movements.isEmpty) {
              return const Text('Todavía no hay movimientos.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (movements.length == InventoryService.historyLimit)
                  const Text('Se muestran los últimos 50 movimientos.'),
                for (final movement in movements)
                  _movementRow(context, movement),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _movementRow(BuildContext context, InventoryMovement movement) {
    final local = movement.createdAt.toLocal();
    final date = MaterialLocalizations.of(context).formatShortDate(local);
    final time = TimeOfDay.fromDateTime(local).format(context);
    final label = switch (movement.movementType) {
      'initial' => 'Stock inicial',
      'purchase' => 'Compra',
      'sale' => 'Venta',
      'adjustment' => 'Ajuste',
      'production_input' => 'Consumo de producción',
      'production_output' => 'Entrada de producción',
      _ => 'Movimiento',
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('$label · ${movement.quantity}'),
      subtitle: Text(
        [
          '$date $time · Stock: ${movement.stockBefore} → ${movement.stockAfter}',
          ?movement.notes,
        ].join('\n'),
      ),
    );
  }

  String _statusLabel(StockStatus status) => switch (status) {
    StockStatus.outOfStock => 'Agotado',
    StockStatus.low => 'Stock bajo',
    StockStatus.sufficient => 'Stock suficiente',
  };
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
    this.action = 'Volver a intentar',
  });

  final String message;
  final VoidCallback onRetry;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: onRetry, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
