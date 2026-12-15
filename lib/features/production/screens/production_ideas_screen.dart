import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/business_art.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/business.dart';
import '../../../models/product.dart';
import '../../../models/production_idea.dart';
import '../../../services/ai_service.dart';
import '../../../services/inventory_service.dart';
import '../../auth/auth_viewmodel.dart';

class ProductionIdeasScreen extends StatefulWidget {
  const ProductionIdeasScreen({
    super.key,
    required this.ai,
    required this.business,
    required this.inventory,
  });

  final AIService ai;
  final Business business;
  final InventoryService inventory;

  @override
  State<ProductionIdeasScreen> createState() => _ProductionIdeasScreenState();
}

class _ProductionIdeasScreenState extends State<ProductionIdeasScreen> {
  List<ProductionIdea>? _ideas;
  String? _error;
  bool _loading = false;
  bool _truncated = false;
  int? _target = 10;

  Future<void> _analyze() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _ideas = null;
    });
    try {
      final result = await widget.ai.planProduction();
      _ideas = result.ideas;
      _truncated = result.truncated;
    } on FunctionException catch (error) {
      final details = error.details;
      _error = switch (details is Map ? details['code'] : null) {
        'daily_limit' => 'Alcanzaste el límite diario de IA del negocio.',
        'provider_limit' =>
          'Gemini está recibiendo demasiadas solicitudes. Intenta más tarde.',
        _ => 'No se pudo analizar el inventario. Vuelve a intentar.',
      };
    } on Exception {
      _error = 'No se pudo analizar el inventario. Vuelve a intentar.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authorized =
        context.watch<AuthViewModel>().user?.id == widget.business.ownerId;
    final ideas = _ideas;
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Production')),
      body: !authorized
          ? const Center(child: Text('Vuelve a iniciar sesión para continuar.'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: BusinessArt(
                          type: widget.business.businessTypeId,
                          variant: 'production',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'De materiales a posibilidades.',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Gemini analiza los materiales y las existencias de tu inventario.',
                      style: TextStyle(color: mutedInk),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _loading ? null : _analyze,
                      icon: const Icon(Icons.analytics_outlined),
                      label: const Text('Analizar mi inventario'),
                    ),
                    const SizedBox(height: 12),
                    if (_loading)
                      const LinearProgressIndicator(
                        semanticsLabel: 'Analizando inventario',
                      ),
                    if (_error case final message?)
                      Semantics(liveRegion: true, child: Text(message)),
                    if (ideas != null && ideas.isEmpty)
                      const Text(
                        'No se encontraron ideas con los materiales disponibles. Revisa que tengas insumos registrados con stock.',
                      ),
                    if (ideas != null && ideas.isNotEmpty) ...[
                      const Text(
                        'Revisa el consumo por pieza sugerido. El cálculo usa el stock de la última consulta.',
                      ),
                      if (_truncated)
                        const Text(
                          'El análisis consideró hasta 100 materiales activos.',
                        ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: _target?.toString() ?? '',
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Piezas que quieres fabricar',
                          errorText: _target == null
                              ? 'Ingresa un entero entre 1 y 10 000.'
                              : null,
                        ),
                        onChanged: (text) {
                          final value = int.tryParse(text.trim());
                          setState(
                            () => _target =
                                value != null && value > 0 && value <= 10000
                                ? value
                                : null,
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      for (final idea in ideas) ...[
                        _IdeaCard(
                          key: ObjectKey(idea),
                          idea: idea,
                          target: _target,
                          getProducts: () =>
                              widget.inventory.getProducts(widget.business.id),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _IdeaCard extends StatefulWidget {
  const _IdeaCard({
    super.key,
    required this.idea,
    required this.target,
    required this.getProducts,
  });

  final ProductionIdea idea;
  final int? target;
  final Future<List<Product>> Function() getProducts;

  @override
  State<_IdeaCard> createState() => _IdeaCardState();
}

class _IdeaCardState extends State<_IdeaCard> {
  final _linked = <int, Product>{};
  late final _amounts = widget.idea.materials
      .map<num?>((material) => material.quantity)
      .toList();

  Future<void> _link(int index, ProductionMaterial material) async {
    final future = widget.getProducts();
    final chosen = await showDialog<Product>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Vincular ${material.name}'),
        content: SizedBox(
          width: 400,
          child: FutureBuilder<List<Product>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return const Text('No se pudo cargar el inventario.');
              }
              final used = _linked.entries
                  .where((entry) => entry.key != index)
                  .map((entry) => entry.value.id)
                  .toSet();
              final tracked = widget.idea.materials
                  .where((item) => item.tracked)
                  .map((item) => (item.name, item.unit))
                  .toSet();
              final options = snapshot.requireData
                  .where(
                    (product) =>
                        product.unit == material.unit &&
                        product.productType != ProductType.manufactured &&
                        !used.contains(product.id) &&
                        !tracked.contains((product.name, product.unit)),
                  )
                  .toList();
              if (options.isEmpty) {
                return Text(
                  'No hay materiales en ${material.unit} que puedas vincular.',
                );
              }
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final product in options)
                      ListTile(
                        title: Text(product.name),
                        subtitle: Text('${product.stock} ${product.unit}'),
                        onTap: () => Navigator.pop(context, product),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
    if (chosen != null && mounted) setState(() => _linked[index] = chosen);
  }

  num? _parse(String text, ProductionMaterial material) {
    final value = num.tryParse(text.trim().replaceAll(',', '.'));
    if (value == null ||
        !value.isFinite ||
        value <= 0 ||
        value > 1000 ||
        (material.wholeUnits && value != value.truncate()) ||
        ((value * 1000).round() - value * 1000).abs() > 0.000001) {
      return null;
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final materials = [
      for (final (index, material) in widget.idea.materials.indexed)
        if (_linked[index] case final product?)
          ProductionMaterial(
            name: product.name,
            stock: product.stock,
            unit: product.unit,
            quantity: material.quantity,
            tracked: true,
          )
        else
          material,
    ];
    final target = widget.target;
    int? capacity;
    final unlinked = materials.any((material) => !material.tracked);
    if (!unlinked && _amounts.every((value) => value != null)) {
      for (final (index, material) in materials.indexed) {
        final available = material.capacity(_amounts[index]!);
        if (capacity == null || available < capacity) capacity = available;
      }
    }
    return Card(
      child: ExpansionTile(
        maintainState: true,
        leading: Icon(
          Icons.auto_awesome_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(widget.idea.name),
        subtitle: Text(
          unlinked
              ? 'Materiales por vincular'
              : capacity == null
              ? 'Revisa el consumo por pieza'
              : 'Capacidad estimada: $capacity piezas',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              if (unlinked)
                const Text(
                  'Vincula los materiales pendientes para calcular la capacidad.',
                  style: TextStyle(color: warning),
                ),
              if (capacity != null)
                Text(
                  'Puedes fabricar hasta $capacity piezas con el stock consultado.',
                ),
              for (final (index, material) in materials.indexed) ...[
                const Divider(height: 12),
                Text(
                  material.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  material.tracked
                      ? 'Disponible: ${material.stock} ${material.unit}'
                      : 'Material sin vincular al inventario',
                ),
                if (!widget.idea.materials[index].tracked)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          _link(index, widget.idea.materials[index]),
                      icon: const Icon(Icons.link),
                      label: Text(
                        material.tracked
                            ? 'Cambiar vínculo'
                            : 'Vincular material',
                      ),
                    ),
                  ),
                TextFormField(
                  initialValue: material.quantity.toString(),
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: !material.wholeUnits,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Consumo por pieza (${material.unit})',
                    errorText: _amounts[index] == null
                        ? 'Ingresa una cantidad válida.'
                        : null,
                  ),
                  onChanged: (text) =>
                      setState(() => _amounts[index] = _parse(text, material)),
                ),
                if (target != null && _amounts[index] != null) ...[
                  Text(
                    'Necesario para $target: ${target * (_amounts[index]! * 1000).round() / 1000} ${material.unit}',
                  ),
                  if (material.tracked)
                    Text(
                      'Faltante para $target: ${material.missing(target, _amounts[index]!)} ${material.unit}',
                    ),
                ],
              ],
            ],
          ),
        ],
      ),
    );
  }
}
