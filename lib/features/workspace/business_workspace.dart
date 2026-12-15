import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/business_experience.dart';
import '../../models/business.dart';
import '../../services/ai_service.dart';
import '../../services/inventory_service.dart';
import '../auth/auth_viewmodel.dart';
import '../dashboard/screens/business_dashboard.dart';
import '../inventory/screens/inventory_screen.dart';
import '../production/screens/production_ideas_screen.dart';
import '../suppliers/screens/suppliers_screen.dart';

enum _Section { home, inventory, production, suppliers, business }

class BusinessWorkspace extends StatefulWidget {
  const BusinessWorkspace({
    super.key,
    required this.business,
    required this.service,
  });

  final Business business;
  final InventoryService service;

  @override
  State<BusinessWorkspace> createState() => _BusinessWorkspaceState();
}

class _BusinessWorkspaceState extends State<BusinessWorkspace> {
  final _inventory = GlobalKey<InventoryScreenState>();
  final _visited = <_Section>{_Section.home};
  _Section _section = _Section.home;

  void _select(_Section next) => setState(() {
    _visited.add(next);
    _section = next;
  });

  Future<void> _openAction(InventoryAction action) async {
    _select(_Section.inventory);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) await _inventory.currentState?.openAction(action);
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.read<AIService?>();
    final business = widget.business;
    final tabs = [
      _Section.home,
      _Section.inventory,
      if (ai != null) _Section.production,
      _Section.suppliers,
      _Section.business,
    ];

    Widget buildSection(_Section section) => switch (section) {
      _Section.home => SafeArea(
        bottom: false,
        child: BusinessDashboard(
          business: business,
          service: widget.service,
          active: _section == _Section.home,
          onInventoryAction: _openAction,
          openProduction: ai == null
              ? null
              : () => _select(_Section.production),
        ),
      ),
      _Section.inventory => InventoryScreen(
        key: _inventory,
        business: business,
        service: widget.service,
        active: _section == _Section.inventory,
        embedded: true,
      ),
      _Section.production => ProductionIdeasScreen(
        ai: ai!,
        business: business,
        inventory: widget.service,
      ),
      _Section.suppliers => SuppliersScreen(
        business: business,
        inventory: widget.service,
        active: _section == _Section.suppliers,
      ),
      _Section.business => _BusinessProfile(business: business),
    };

    return Scaffold(
      body: IndexedStack(
        index: tabs.indexOf(_section),
        children: [
          for (final section in tabs)
            KeyedSubtree(
              key: ValueKey(section),
              child: TickerMode(
                enabled: section == _section,
                child: _visited.contains(section)
                    ? buildSection(section)
                    : const SizedBox(),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: NavigationBar(
            height: 62,
            backgroundColor: forest,
            indicatorColor: brandGreen.withValues(alpha: .13),
            labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
            selectedIndex: tabs.indexOf(_section),
            onDestinationSelected: (index) => _select(tabs[index]),
            destinations: [for (final section in tabs) _destination(section)],
          ),
        ),
      ),
    );
  }

  NavigationDestination _destination(_Section section) {
    final (icon, label) = switch (section) {
      _Section.home => (Icons.home_outlined, 'Inicio'),
      _Section.inventory => (Icons.inventory_2_outlined, 'Inventario'),
      _Section.production => (Icons.auto_awesome_outlined, 'IA'),
      _Section.suppliers => (Icons.local_shipping_outlined, 'Abasto'),
      _Section.business => (Icons.storefront_outlined, 'Mi negocio'),
    };
    return NavigationDestination(
      icon: Icon(icon, color: mutedInk),
      selectedIcon: Icon(icon, color: brandGreen),
      label: label,
    );
  }
}

class _BusinessProfile extends StatelessWidget {
  const _BusinessProfile({required this.business});

  final Business business;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final experience = BusinessExperience.forType(business.businessTypeId);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi negocio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(experience.icon, color: experience.accent),
                  title: Text(business.name),
                  subtitle: Text(experience.label),
                ),
                if (business.city case final city?)
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(city),
                  ),
                if (auth.user?.email case final email?)
                  ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: Text(email),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: auth.busy ? null : auth.signOut,
            icon: const Icon(Icons.logout),
            label: Text(auth.busy ? 'Cerrando sesión…' : 'Cerrar sesión'),
          ),
          if (auth.message case final message?) Text(message),
        ],
      ),
    );
  }
}
