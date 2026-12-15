import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/brand_panel.dart';
import '../../../models/production_idea.dart';
import '../../../services/ai_service.dart';
import '../../auth/auth_viewmodel.dart';

class ProductionIdeasScreen extends StatefulWidget {
  const ProductionIdeasScreen({
    super.key,
    required this.ai,
    required this.ownerId,
  });

  final AIService ai;
  final String ownerId;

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
        context.watch<AuthViewModel>().user?.id == widget.ownerId;
    final ideas = _ideas;
    return Scaffold(
      appBar: AppBar(title: const Text('Ideas de producción')),
      body: !authorized
          ? const Center(child: Text('Vuelve a iniciar sesión para continuar.'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const BrandPanel(
                      title: '¿Qué puedes fabricar?',
                      subtitle: 'Gemini analiza los nombres, unidades y existencias de tus materiales.',
                      icon: Icons.auto_awesome_outlined,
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
  const _IdeaCard({super.key, required this.idea, required this.target});

  final ProductionIdea idea;
  final int? target;

  @override
  State<_IdeaCard> createState() => _IdeaCardState();
}

class _IdeaCardState extends State<_IdeaCard> {
  late final _amounts = widget.idea.materials
      .map<num?>((material) => material.quantity)
      .toList();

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
    final materials = widget.idea.materials;
    final target = widget.target;
    int? capacity;
    if (_amounts.every((value) => value != null)) {
      for (final (index, material) in materials.indexed) {
        final available = material.capacity(_amounts[index]!);
        if (capacity == null || available < capacity) capacity = available;
      }
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              widget.idea.name,
              style: Theme.of(context).textTheme.titleLarge,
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
              if (target != null && _amounts[index] != null)
                Text(
                  'Faltante para $target: ${material.missing(target, _amounts[index]!)} ${material.unit}',
                ),
            ],
          ],
        ),
      ),
    );
  }
}
