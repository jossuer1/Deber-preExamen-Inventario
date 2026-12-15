import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/brand_panel.dart';
import '../../../core/theme/business_experience.dart';
import '../../../models/business_type.dart';
import '../../../services/ai_service.dart';
import '../../../services/inventory_service.dart';
import '../../auth/auth_viewmodel.dart';
import '../../dashboard/screens/business_dashboard.dart';
import '../../inventory/screens/inventory_screen.dart';
import '../../production/screens/production_ideas_screen.dart';
import '../../suppliers/screens/suppliers_screen.dart';
import '../business_viewmodel.dart';

class BusinessSetup extends StatelessWidget {
  const BusinessSetup({super.key, this.inventoryService});

  final InventoryService? inventoryService;

  Future<void> _open(BuildContext context, Widget screen) {
    final auth = context.read<AuthViewModel>();
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ChangeNotifierProvider.value(value: auth, child: screen),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BusinessViewModel>();
    if (model.loading) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Cargando negocio'),
      );
    }
    if (model.loadError case final message?) {
      return _RetryBusinessLoad(message: message);
    }
    if (model.business case final business?) {
      final service = inventoryService;
      final ai = context.read<AIService?>();
      final experience = BusinessExperience.forType(business.businessTypeId);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BrandPanel(
            title: business.name,
            subtitle: [experience.label, ?business.city].join(' · '),
            icon: experience.icon,
            accent: experience.accent,
          ),
          if (service != null) ...[
            const SizedBox(height: 20),
            BusinessDashboard(
              key: ValueKey(business.id),
              business: business,
              service: service,
              openInventory: () => _open(
                context,
                InventoryScreen(business: business, service: service),
              ),
              openSuppliers: () => _open(
                context,
                SuppliersScreen(business: business, inventory: service),
              ),
              openProduction: ai == null
                  ? null
                  : () => _open(
                      context,
                      ProductionIdeasScreen(
                        ai: ai,
                        business: business,
                        inventory: service,
                      ),
                    ),
            ),
          ],
        ],
      );
    }
    if (model.types.isEmpty) {
      return const _RetryBusinessLoad(
        message: 'No hay modalidades disponibles.',
      );
    }
    return const _BusinessForm();
  }
}

class _RetryBusinessLoad extends StatelessWidget {
  const _RetryBusinessLoad({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(message),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: context.read<BusinessViewModel>().load,
          child: const Text('Volver a intentar'),
        ),
      ],
    );
  }
}

class _BusinessForm extends StatefulWidget {
  const _BusinessForm();

  @override
  State<_BusinessForm> createState() => _BusinessFormState();
}

class _BusinessFormState extends State<_BusinessForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController();
  BusinessType? _type;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BusinessViewModel>();
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BrandPanel(
            title: 'Configura tu negocio',
            icon: BusinessExperience.forType(_type?.id).icon,
            accent: BusinessExperience.forType(_type?.id).accent,
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<BusinessType>(
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Modalidad',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final type in model.types)
                DropdownMenuItem(value: type, child: Text(type.name)),
            ],
            onChanged: model.saving
                ? null
                : (type) => setState(() => _type = type),
            validator: (type) =>
                type == null ? 'Selecciona una modalidad.' : null,
          ),
          if (_type case final type?) ...[
            const SizedBox(height: 8),
            Text('Categorías iniciales: ${type.defaultCategories.join(', ')}'),
          ],
          const SizedBox(height: 16),
          TextFormField(
            controller: _name,
            enabled: !model.saving,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nombre del negocio',
              border: OutlineInputBorder(),
            ),
            validator: (name) => (name?.trim().isEmpty ?? true)
                ? 'Ingresa el nombre del negocio.'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _city,
            enabled: !model.saving,
            decoration: const InputDecoration(
              labelText: 'Ciudad (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
          if (model.saveError case final message?) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(message)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: model.saving
                ? null
                : () {
                    if (!_form.currentState!.validate()) return;
                    model.create(
                      businessTypeId: _type!.id,
                      name: _name.text,
                      city: _city.text,
                    );
                  },
            child: Text(model.saving ? 'Guardando…' : 'Crear negocio'),
          ),
        ],
      ),
    );
  }
}
