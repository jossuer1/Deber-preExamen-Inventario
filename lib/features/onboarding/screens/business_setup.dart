import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/brand_panel.dart';
import '../../../core/theme/business_experience.dart';
import '../../../models/business_type.dart';
import '../../../services/inventory_service.dart';
import '../../auth/auth_viewmodel.dart';
import '../../workspace/business_workspace.dart';
import '../business_viewmodel.dart';

class BusinessSetup extends StatelessWidget {
  const BusinessSetup({
    super.key,
    this.inventoryService,
    this.fullScreen = false,
  });

  final InventoryService? inventoryService;
  final bool fullScreen;

  Widget _frame(BuildContext context, Widget child) {
    if (!fullScreen) return child;
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  child,
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: auth.busy ? null : auth.signOut,
                    child: const Text('Cerrar sesión'),
                  ),
                  if (auth.message case final message?) Text(message),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BusinessViewModel>();
    if (model.loading) {
      return _frame(
        context,
        const Center(
          child: CircularProgressIndicator(semanticsLabel: 'Cargando negocio'),
        ),
      );
    }
    if (model.loadError case final message?) {
      return _frame(context, _RetryBusinessLoad(message: message));
    }
    if (model.business case final business?) {
      final service = inventoryService;
      final experience = BusinessExperience.forType(business.businessTypeId);
      if (fullScreen && service != null) {
        return BusinessWorkspace(
          key: ValueKey(business.id),
          business: business,
          service: service,
        );
      }
      return BrandPanel(
        title: business.name,
        subtitle: [experience.label, ?business.city].join(' · '),
        icon: experience.icon,
        accent: experience.accent,
      );
    }
    if (model.types.isEmpty) {
      return _frame(
        context,
        const _RetryBusinessLoad(message: 'No hay modalidades disponibles.'),
      );
    }
    return _frame(context, const _BusinessForm());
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
