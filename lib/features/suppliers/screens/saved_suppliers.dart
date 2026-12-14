import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/business.dart';
import '../../../services/supplier_service.dart';

class SavedSuppliers extends StatefulWidget {
  const SavedSuppliers({
    super.key,
    required this.business,
    required this.service,
    required this.openAddress,
  });

  final Business business;
  final SupplierService service;
  final ValueChanged<Supplier> openAddress;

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
      OutlinedButton.icon(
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
            children: [
              for (final supplier in suppliers)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(supplier.name),
                  subtitle: Text([supplier.address, ?supplier.city].join(', ')),
                  onTap: () => widget.openAddress(supplier),
                  trailing: IconButton(
                    tooltip: 'Editar proveedor',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(supplier),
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
  });

  final Business business;
  final SupplierService service;
  final Supplier? supplier;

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
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final city = _city.text.trim();
      await widget.service.save(
        businessId: widget.business.id,
        supplierId: widget.supplier?.id,
        name: _name.text.trim(),
        address: _address.text.trim(),
        city: city.isEmpty ? null : city,
      );
      if (mounted) Navigator.pop(context);
    } on PostgrestException catch (error) {
      _error = error.code == '23505'
          ? 'Ya hay un proveedor guardado con ese nombre y dirección.'
          : 'No se pudo guardar el proveedor.';
    } on Exception {
      _error = 'No se pudo confirmar si se guardó. Puedes cerrar y revisar la lista.';
    } finally {
      if (mounted) setState(() => _saving = false);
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
    canPop: !_saving,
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
              TextFormField(
                controller: _address,
                enabled: !_saving,
                maxLength: 180,
                decoration: const InputDecoration(labelText: 'Dirección'),
                validator: _required,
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
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando…' : 'Guardar'),
        ),
      ],
    ),
  );
}
