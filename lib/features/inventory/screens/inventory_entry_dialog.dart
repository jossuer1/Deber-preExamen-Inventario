import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../models/category.dart';
import '../../../models/product.dart';
import '../../../services/ai_service.dart';
import '../../../services/inventory_service.dart';

class InventoryEntryDialog extends StatefulWidget {
  const InventoryEntryDialog.product({
    super.key,
    required this.service,
    required this.categories,
    this.suggestion,
  }) : product = null,
       isSale = false;

  const InventoryEntryDialog.movement({
    super.key,
    required this.service,
    required this.product,
    required this.isSale,
  }) : categories = const [],
       suggestion = null;

  final InventoryService service;
  final List<Category> categories;
  final Product? product;
  final bool isSale;
  final ProductSuggestion? suggestion;

  @override
  State<InventoryEntryDialog> createState() => _InventoryEntryDialogState();
}

class _InventoryEntryDialogState extends State<InventoryEntryDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _minimum = TextEditingController();
  final _salePrice = TextEditingController();
  final _notes = TextEditingController();
  final _operationId = const Uuid().v4();
  Category? _category;
  ProductType _type = ProductType.commercial;
  String _unit = 'unit';
  bool _saving = false;
  bool _outcomeUnknown = false;
  String? _error;

  bool get _creating => widget.product == null;
  bool get _editing => !_saving && !_outcomeUnknown;
  int get _quantityDecimals =>
      const {'unit', 'box', 'roll'}.contains(widget.product?.unit ?? _unit)
      ? 0
      : 3;

  @override
  void initState() {
    super.initState();
    if (widget.suggestion case final suggestion?) {
      _name.text = suggestion.name ?? '';
      _category = widget.categories
          .where((category) => category.id == suggestion.categoryId)
          .firstOrNull;
      final unit = suggestion.unit;
      if (const {'unit', 'm', 'kg', 'l', 'box', 'roll'}.contains(unit)) {
        _unit = unit!;
      }
    }
    final price = widget.product?.salePrice;
    if (widget.isSale && price != null) {
      _price.text = price.toString();
    }
  }

  @override
  void dispose() {
    for (final field in [
      _name,
      _quantity,
      _price,
      _minimum,
      _salePrice,
      _notes,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final quantity = _read(_quantity) ?? 0;
    final price = _read(_price) ?? 0;
    final product = widget.product;
    try {
      if (product == null) {
        await widget.service.createProduct(
          operationId: _operationId,
          categoryId: _category!.id,
          name: _name.text.trim(),
          type: _type,
          unit: _unit,
          minStock: _read(_minimum) ?? 0,
          initialStock: quantity,
          initialCost: price,
          salePrice: _read(_salePrice),
        );
      } else {
        if (widget.isSale && !_outcomeUnknown && price < product.averageCost) {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Venta por debajo del costo'),
              content: const Text(
                'El precio es menor al costo promedio actual.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Volver'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Vender de todos modos'),
                ),
              ],
            ),
          );
          if (confirmed != true || !mounted) return;
        }
        final notes = _notes.text.trim();
        await widget.service.registerMovement(
          operationId: _operationId,
          productId: product.id,
          isSale: widget.isSale,
          quantity: quantity,
          price: price,
          notes: notes.isEmpty ? null : notes,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (error) {
      _error = switch (error.code) {
        'P0001' => 'Stock insuficiente para registrar la venta.',
        '22023' || '22003' => 'Revisa los datos y vuelve a intentar.',
        '42501' => 'Tu sesión no tiene acceso a esta operación.',
        _ => null,
      };
      if (_error == null) _markUnknown();
    } on Exception {
      _markUnknown();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _markUnknown() {
    _outcomeUnknown = true;
    _error =
        'No se pudo confirmar el resultado. Reintenta con los mismos datos '
        'o cierra y actualiza el inventario antes de registrar otra operación.';
  }

  num? _read(TextEditingController field) =>
      num.tryParse(field.text.trim().replaceAll(',', '.'));

  Widget _number(
    String label,
    TextEditingController field, {
    required int decimals,
    bool required = false,
    bool positive = false,
    String? Function(num)? check,
  }) {
    final pattern = decimals == 0
        ? RegExp(r'^\d+$')
        : RegExp('^\\d+(?:[.,]\\d{1,$decimals})?\$');
    return TextFormField(
      controller: field,
      enabled: _editing,
      keyboardType: TextInputType.numberWithOptions(decimal: decimals > 0),
      decoration: InputDecoration(labelText: label),
      validator: (input) {
        final text = input?.trim() ?? '';
        if (text.isEmpty && !required) return null;
        if (!pattern.hasMatch(text)) {
          return decimals == 0
              ? 'Ingresa un número entero.'
              : 'Usa hasta $decimals decimales.';
        }
        final value = _read(field);
        if (value == null ||
            !value.isFinite ||
            value >= (decimals == 4 ? 10000000000 : 100000000000)) {
          return 'El valor supera el límite permitido.';
        }
        if (positive && value == 0) {
          return 'Ingresa una cantidad mayor que cero.';
        }
        return check?.call(value);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
          _creating
              ? 'Nuevo producto'
              : widget.isSale
              ? 'Registrar venta'
              : 'Registrar compra',
        ),
        content: SizedBox(
          width: 430,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  if (_creating) ...[
                    TextFormField(
                      controller: _name,
                      enabled: _editing,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del producto',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Ingresa el nombre.'
                          : null,
                    ),
                    DropdownButtonFormField<Category>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: [
                        for (final category in widget.categories)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category.name),
                          ),
                      ],
                      onChanged: _editing
                          ? (value) => setState(() => _category = value)
                          : null,
                      validator: (value) =>
                          value == null ? 'Selecciona una categoría.' : null,
                    ),
                    DropdownButtonFormField<ProductType>(
                      initialValue: _type,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de producto',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ProductType.commercial,
                          child: Text('Comercial'),
                        ),
                        DropdownMenuItem(
                          value: ProductType.rawMaterial,
                          child: Text('Materia prima'),
                        ),
                      ],
                      onChanged: _editing
                          ? (value) => setState(() => _type = value!)
                          : null,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _unit,
                      decoration: const InputDecoration(
                        labelText: 'Unidad de medida',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'unit',
                          child: Text('Unidades'),
                        ),
                        DropdownMenuItem(value: 'm', child: Text('Metros')),
                        DropdownMenuItem(
                          value: 'kg',
                          child: Text('Kilogramos'),
                        ),
                        DropdownMenuItem(value: 'l', child: Text('Litros')),
                        DropdownMenuItem(value: 'box', child: Text('Cajas')),
                        DropdownMenuItem(value: 'roll', child: Text('Rollos')),
                      ],
                      onChanged: _editing
                          ? (value) => setState(() => _unit = value!)
                          : null,
                    ),
                    _number(
                      'Stock mínimo',
                      _minimum,
                      decimals: _quantityDecimals,
                    ),
                    _number(
                      'Stock inicial',
                      _quantity,
                      decimals: _quantityDecimals,
                    ),
                    _number(
                      'Costo unitario inicial',
                      _price,
                      decimals: 4,
                      check: (value) {
                        if (value > 0 && (_read(_quantity) ?? 0) == 0) {
                          return 'Ingresa también el stock inicial.';
                        }
                        return null;
                      },
                    ),
                    _number(
                      'Precio de venta (opcional)',
                      _salePrice,
                      decimals: 4,
                    ),
                  ] else ...[
                    Text(
                      widget.product!.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    _number(
                      'Cantidad (${widget.product!.unit})',
                      _quantity,
                      decimals: _quantityDecimals,
                      required: true,
                      positive: true,
                    ),
                    _number(
                      widget.isSale
                          ? 'Precio unitario de venta'
                          : 'Costo unitario de compra',
                      _price,
                      decimals: 4,
                      required: true,
                    ),
                    TextFormField(
                      controller: _notes,
                      enabled: _editing,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Nota (opcional)',
                      ),
                    ),
                  ],
                  if (_error case final error?)
                    Semantics(liveRegion: true, child: Text(error)),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : () => Navigator.pop(context, _outcomeUnknown),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(
              _saving
                  ? 'Guardando…'
                  : _outcomeUnknown
                  ? 'Reintentar'
                  : 'Guardar',
            ),
          ),
        ],
      ),
    );
  }
}
