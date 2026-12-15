import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/business_art.dart';
import '../../../models/business.dart';
import '../../../models/product.dart';
import '../../../services/inventory_service.dart';
import '../../../services/location_service.dart';
import '../../../services/supplier_service.dart';
import '../../auth/auth_viewmodel.dart';
import '../../inventory/stock_status.dart';
import 'saved_suppliers.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({
    super.key,
    required this.business,
    required this.inventory,
    this.location = const LocationService(),
    this.active = true,
  });

  final Business business;
  final InventoryService inventory;
  final LocationService location;
  final bool active;

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final _form = GlobalKey<FormState>();
  final _product = TextEditingController();
  late final _city = TextEditingController(text: widget.business.city);
  late Future<List<Product>> _lowStock = _loadLowStock();
  Position? _position;
  bool _locating = false;
  String? _locationError;

  @override
  void didUpdateWidget(covariant SuppliersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _lowStock = _loadLowStock();
  }

  Future<List<Product>> _loadLowStock() async {
    final products = await widget.inventory.getProducts(widget.business.id);
    return products
        .where((item) => item.stockStatus != StockStatus.sufficient)
        .toList();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
      _position = null;
    });
    try {
      _position = await widget.location.getCurrentLocation();
    } on FormatException catch (error) {
      _locationError = error.message;
    } on Exception {
      _locationError =
          'No se pudo obtener tu ubicación. Puedes buscar por ciudad.';
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _open(Uri uri) async {
    try {
      if (await widget.location.openMaps(uri)) return;
    } on Exception {
      // Se informa el mismo error cuando el dispositivo no puede abrir el enlace.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir Google Maps.')),
    );
  }

  Future<void> _search() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(sheet).bottom + 24,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Buscar proveedores',
              style: Theme.of(sheet).textTheme.titleLarge,
            ),
            TextFormField(
              controller: _product,
              maxLength: 150,
              decoration: const InputDecoration(
                labelText: 'Producto o categoría',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe qué producto necesitas.'
                  : null,
            ),
            TextFormField(
              controller: _city,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Ciudad (opcional)'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                final uri = widget.location.supplierSearch(
                  _product.text,
                  _city.text,
                );
                Navigator.pop(sheet);
                _open(uri);
              },
              icon: const Icon(Icons.open_in_new),
              label: const Text('Buscar en Google Maps'),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _product.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn =
        context.watch<AuthViewModel>().user?.id == widget.business.ownerId;
    final theme = Theme.of(context);
    final suppliers = context.read<SupplierService?>();
    return Scaffold(
      appBar: AppBar(title: const Text('Abastecimiento')),
      body: !signedIn
          ? const Center(child: Text('Vuelve a iniciar sesión para continuar.'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _search,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FractionallySizedBox(
                                  widthFactor: .35,
                                  heightFactor: 1,
                                  child: BusinessArt(
                                    type: widget.business.businessTypeId,
                                    variant: 'suppliers',
                                  ),
                                ),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: .67,
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 5,
                                  children: [
                                    const Icon(Icons.map_outlined),
                                    Text(
                                      'Buscar proveedores',
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    const Text(
                                      'Por producto y ciudad en Google Maps',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (suppliers != null) ...[
                      SavedSuppliers(
                        business: widget.business,
                        service: suppliers,
                        location: widget.location,
                        openAddress: (supplier) {
                          if (supplier.latitude case final latitude?) {
                            _open(
                              widget.location.coordinatesOnMap(
                                latitude,
                                supplier.longitude!,
                              ),
                            );
                          } else if (supplier.address case final address?) {
                            _open(
                              widget.location.supplierAddress(
                                address,
                                supplier.city,
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(height: 36),
                    ],
                    OutlinedButton.icon(
                      onPressed: _locating ? null : _locate,
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        _locating
                            ? 'Obteniendo ubicación…'
                            : 'Obtener mi ubicación',
                      ),
                    ),
                    if (_locationError case final message?)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(message),
                        ),
                      ),
                    if (_position case final position?)
                      TextButton.icon(
                        onPressed: () =>
                            _open(widget.location.positionOnMap(position)),
                        icon: const Icon(Icons.location_on_outlined),
                        label: const Text('Ver mi ubicación en Google Maps'),
                      ),
                    const SizedBox(height: 24),
                    Text(
                      'Productos para reponer',
                      style: theme.textTheme.titleLarge,
                    ),
                    FutureBuilder<List<Product>>(
                      future: _lowStock,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (snapshot.hasError) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'No se pudo cargar la lista de reposición.',
                            ),
                            trailing: TextButton(
                              onPressed: () {
                                final next = _loadLowStock();
                                setState(() {
                                  _lowStock = next;
                                });
                              },
                              child: const Text('Reintentar'),
                            ),
                          );
                        }
                        final products = snapshot.requireData;
                        if (products.isEmpty) {
                          return const Text('No hay productos para reponer.');
                        }
                        return Column(
                          children: [
                            for (final product in products)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(product.name),
                                subtitle: Text(
                                  product.minimumRestockQuantity > 0
                                      ? 'Faltan ${product.minimumRestockQuantity} ${product.unit} para llegar al mínimo.'
                                      : product.stock == 0
                                      ? 'Agotado.'
                                      : 'Stock en el mínimo.',
                                ),
                                trailing: IconButton(
                                  onPressed: () => _open(
                                    widget.location.supplierSearch(
                                      product.name,
                                      _city.text,
                                    ),
                                  ),
                                  tooltip:
                                      'Buscar proveedores de ${product.name}',
                                  icon: const Icon(Icons.open_in_new),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
