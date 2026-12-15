import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/business.dart';
import '../../../services/location_service.dart';
import '../../../services/supplier_service.dart';

class SavedSuppliers extends StatefulWidget {
  const SavedSuppliers({
    super.key,
    required this.business,
    required this.service,
    required this.openAddress,
    required this.location,
  });

  final Business business;
  final SupplierService service;
  final ValueChanged<Supplier> openAddress;
  final LocationService location;

  @override
  State<SavedSuppliers> createState() => _SavedSuppliersState();
}

class _SavedSuppliersState extends State<SavedSuppliers> {
  late Future<List<Supplier>> _suppliers = widget.service.list(
    widget.business.id,
  );

  void _refresh() {
    final next = widget.service.list(widget.business.id);
    setState(() {
      _suppliers = next;
    });
  }

  Future<void> _edit([Supplier? supplier]) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SupplierEditor(
        business: widget.business,
        service: widget.service,
        supplier: supplier,
        location: widget.location,
      ),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Mis proveedores', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('Agregar proveedor'),
      ),
      FutureBuilder<List<Supplier>>(
        future: _suppliers,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator(
              semanticsLabel: 'Cargando proveedores',
            );
          }
          if (snapshot.hasError) {
            return ListTile(
              title: const Text('No se pudieron cargar los proveedores.'),
              trailing: TextButton(
                onPressed: _refresh,
                child: const Text('Reintentar'),
              ),
            );
          }
          final suppliers = snapshot.requireData;
          if (suppliers.isEmpty) {
            return const Text('Aún no has guardado proveedores.');
          }
          return Column(
            spacing: 8,
            children: [
              for (final supplier in suppliers)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(supplier.name),
                    subtitle: Text(
                      [
                        ?supplier.address,
                        ?supplier.city,
                        if (supplier.latitude != null) 'Punto GPS guardado',
                      ].join(' · '),
                    ),
                    onTap: () => widget.openAddress(supplier),
                    trailing: IconButton(
                      tooltip: 'Editar proveedor',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _edit(supplier),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _SupplierEditor extends StatefulWidget {
  const _SupplierEditor({
    required this.business,
    required this.service,
    this.supplier,
    required this.location,
  });

  final Business business;
  final SupplierService service;
  final Supplier? supplier;
  final LocationService location;

  @override
  State<_SupplierEditor> createState() => _SupplierEditorState();
}

class _SupplierEditorState extends State<_SupplierEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.supplier?.name);
  late final _address = TextEditingController(text: widget.supplier?.address);
  late final _city = TextEditingController(
    text: widget.supplier == null
        ? widget.business.city
        : widget.supplier?.city,
  );
  bool _saving = false;
  bool _locating = false;
  late double? _latitude = widget.supplier?.latitude;
  late double? _longitude = widget.supplier?.longitude;
  String? _error;

  Future<void> _save() async {
    if (_saving || _locating || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final city = _city.text.trim();
      final address = _address.text.trim();
      await widget.service.save(
        businessId: widget.business.id,
        supplierId: widget.supplier?.id,
        name: _name.text.trim(),
        address: address.isEmpty ? null : address,
        city: city.isEmpty ? null : city,
        latitude: _latitude,
        longitude: _longitude,
      );
      if (mounted) Navigator.pop(context);
    } on PostgrestException catch (error) {
      _error = error.code == '23505'
          ? 'Ya hay un proveedor guardado con ese nombre y ubicación.'
          : 'No se pudo guardar el proveedor.';
    } on Exception {
      _error = 'No se pudo confirmar si se guardó. Puedes cerrar y revisar la lista.';
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _captureLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final position = await widget.location.getCurrentLocation();
      if (!mounted) return;
      _latitude = position.latitude;
      _longitude = position.longitude;
    } on FormatException catch (error) {
      _error = error.message;
    } on Exception {
      _error =
          'No se pudo obtener la ubicación. Reintenta o escribe la dirección.';
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Completa este campo.' : null;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && !_locating,
    child: AlertDialog(
      title: Text(
        widget.supplier == null ? 'Agregar proveedor' : 'Editar proveedor',
      ),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                enabled: !_saving,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: _required,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saving || _locating ? null : _captureLocation,
                icon: const Icon(Icons.my_location),
                label: Text(
                  _locating
                      ? 'Obteniendo ubicación…'
                      : 'Usar mi ubicación actual',
                ),
              ),
              if (_latitude case final latitude?)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle_outline),
                  title: const Text('Ubicación capturada'),
                  subtitle: Text(
                    '${latitude.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Quitar ubicación',
                    onPressed: _saving || _locating
                        ? null
                        : () => setState(() {
                            _latitude = null;
                            _longitude = null;
                          }),
                    icon: const Icon(Icons.close),
                  ),
                ),
              TextFormField(
                controller: _address,
                enabled: !_saving,
                maxLength: 180,
                decoration: InputDecoration(
                  labelText: _latitude == null
                      ? 'Dirección'
                      : 'Dirección (opcional)',
                ),
                validator: (value) =>
                    _latitude == null && (value?.trim().isEmpty ?? true)
                    ? 'Escribe la dirección o captura tu ubicación.'
                    : null,
              ),
              TextFormField(
                controller: _city,
                enabled: !_saving,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Ciudad (opcional)',
                ),
              ),
              if (_error case final error?)
                Semantics(liveRegion: true, child: Text(error)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving || _locating ? null : () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          onPressed: _saving || _locating ? null : _save,
          child: Text(_saving ? 'Guardando…' : 'Guardar'),
        ),
      ],
    ),
  );
}
