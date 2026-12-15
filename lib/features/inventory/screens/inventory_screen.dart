import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/brand_panel.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/business_art.dart';
import '../../../core/theme/business_experience.dart';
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

enum InventoryAction { scan, create, sale, purchase }

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    super.key,
    required this.business,
    required this.service,
    this.active = true,
    this.embedded = false,
  });

  final Business business;
  final InventoryService service;
  final bool active;
  final bool embedded;

  @override
  State<InventoryScreen> createState() => InventoryScreenState();
}

class InventoryScreenState extends State<InventoryScreen> {
  late Future<_Inventory> _inventory = _loadInventory();
  Future<List<InventoryMovement>>? _history;
  String? _productId;
  String _query = '';
  String _category = '';
  String _stockFilter = '';
  bool _grid = true;

  Future<void> openAction(InventoryAction action) async {
    final _Inventory data;
    try {
      data = await _inventory;
    } catch (_) {
      return;
    }
    if (!mounted || !widget.active) return;
    final ai = context.read<AIService?>();
    switch (action) {
      case InventoryAction.scan:
        if (ai != null && data.categories.isNotEmpty) {
          await _openScanner(data.categories, ai);
        }
      case InventoryAction.create:
        if (data.categories.isNotEmpty) {
          await _openEntry(
            InventoryEntryDialog.product(
              service: widget.service,
              categories: data.categories,
            ),
          );
        }
      case InventoryAction.purchase:
      case InventoryAction.sale:
        final sale = action == InventoryAction.sale;
        final product = await showDialog<Product>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(
              sale ? 'Producto para vender' : 'Producto para comprar',
            ),
            children: [
              for (final item in data.products)
                SimpleDialogOption(
                  onPressed: sale && item.stock == 0
                      ? null
                      : () => Navigator.pop(context, item),
                  child: Text(
                    '${item.name} · ${_quantity(item.stock, item.unit)}',
                  ),
                ),
              if (data.products.isEmpty)
                const SimpleDialogOption(
                  child: Text('Registra un producto primero.'),
                ),
            ],
          ),
        );
        if (mounted && product != null) {
          await _openEntry(
            InventoryEntryDialog.movement(
              service: widget.service,
              product: product,
              isSale: sale,
            ),
          );
        }
    }
  }

  String _quantity(num amount, String unit) {
    final value = amount.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$value ${unit == 'unit' ? 'u.' : unit}';
  }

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
      canPop: !widget.active || _productId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (widget.active && !didPop && _productId != null) _closeProduct();
      },
      child: Scaffold(
        appBar: widget.embedded && _productId == null
            ? null
            : AppBar(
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
        body: SafeArea(
          top: widget.embedded && _productId == null,
          bottom: false,
          child: Center(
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
      ),
    );
  }

  Widget _productList(_Inventory data) {
    final ai = context.read<AIService?>();
    final experience = BusinessExperience.forType(
      widget.business.businessTypeId,
    );
    final names = {
      for (final category in data.categories) category.id: category.name,
    };
    final query = _query.trim().toLowerCase();
    final products = data.products
        .where(
          (product) =>
              (product.name.toLowerCase().contains(query) ||
                  (names[product.categoryId] ?? '').toLowerCase().contains(
                    query,
                  )) &&
              (_category.isEmpty || product.categoryId == _category) &&
              (_stockFilter.isEmpty ||
                  product.stockStatus.name == _stockFilter),
        )
        .toList();
    final categories = data.categories;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Inventario',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    Tooltip(
                      message: 'Nuevo producto',
                      child: FilledButton(
                        onPressed: categories.isEmpty
                            ? null
                            : () => openAction(InventoryAction.create),
                        child: const Icon(Icons.add),
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  initialValue: _query,
                  onChanged: (text) => setState(() => _query = text),
                  decoration: const InputDecoration(
                    labelText: 'Buscar producto o categoría',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: _category.isEmpty,
                        onSelected: (_) => setState(() => _category = ''),
                      ),
                      for (final category in categories)
                        ChoiceChip(
                          label: Text(category.name),
                          selected: _category == category.id,
                          onSelected: (_) =>
                              setState(() => _category = category.id),
                        ),
                    ],
                  ),
                ),
                if (ai != null && categories.isNotEmpty)
                  Card(
                    color: elevatedSurface,
                    child: ListTile(
                      leading: const Icon(
                        Icons.document_scanner_outlined,
                        color: brandGreen,
                      ),
                      title: const Text('Reconocer producto'),
                      subtitle: const Text(
                        'SMART VISION',
                        style: TextStyle(color: brandGreen, fontSize: 11),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: brandGreen,
                      ),
                      onTap: () => _openScanner(categories, ai),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${products.length} productos',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Filtrar por stock',
                      initialValue: _stockFilter,
                      icon: Icon(
                        Icons.tune,
                        color: _stockFilter.isEmpty ? mutedInk : brandGreen,
                      ),
                      onSelected: (value) =>
                          setState(() => _stockFilter = value),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: '',
                          child: Text('Todos los estados'),
                        ),
                        for (final status in StockStatus.values)
                          PopupMenuItem(
                            value: status.name,
                            child: Text(_statusLabel(status)),
                          ),
                      ],
                    ),
                    IconButton(
                      tooltip: _grid ? 'Vista de lista' : 'Vista de cuadrícula',
                      onPressed: () => setState(() => _grid = !_grid),
                      icon: Icon(
                        _grid
                            ? Icons.view_list_outlined
                            : Icons.grid_view_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (products.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Icon(experience.icon, size: 36, color: experience.accent),
                    Text(
                      categories.isEmpty
                          ? 'El negocio necesita una categoría para registrar productos.'
                          : data.products.isEmpty
                          ? 'Todavía no tienes productos registrados.'
                          : 'No hay productos que coincidan con la búsqueda.',
                      textAlign: TextAlign.center,
                    ),
                    if (data.products.isEmpty && categories.isNotEmpty)
                      Text(
                        experience.emptyInventory,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: mutedInk),
                      ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: _grid
                ? SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 260,
                          mainAxisExtent: 206,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                    itemCount: products.length,
                    itemBuilder: (_, index) =>
                        _catalogCard(products[index], names, experience),
                  )
                : SliverList.separated(
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) =>
                        _catalogCard(products[index], names, experience),
                  ),
          ),
      ],
    );
  }

  Widget _catalogCard(
    Product product,
    Map<String, String> names,
    BusinessExperience experience,
  ) {
    final category = names[product.categoryId];
    final status = product.stockStatus;
    final tone = switch (status) {
      StockStatus.sufficient => success,
      StockStatus.low => warning,
      StockStatus.outOfStock => danger,
    };
    final icon = experience.iconForCategory(category);
    final subtitle = [?category, _statusLabel(status)].join(' · ');
    final stock = _quantity(product.stock, product.unit);
    final price = product.salePrice;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: _grid
          ? InkWell(
              onTap: () => _openProduct(product),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            BusinessArt(
                              type: widget.business.businessTypeId,
                              variant: category ?? '',
                            ),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  icon,
                                  color: experience.accent,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: tone),
                    ),
                    Text(
                      [
                        stock,
                        if (price != null)
                          '${widget.business.currency} ${price.toStringAsFixed(2)}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            )
          : ListTile(
              leading: CircleAvatar(
                backgroundColor: experience.accent.withValues(alpha: .12),
                child: Icon(icon, color: experience.accent),
              ),
              title: Text(product.name),
              subtitle: Text(subtitle, style: TextStyle(color: tone)),
              trailing: Text(stock),
              onTap: () => _openProduct(product),
            ),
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
