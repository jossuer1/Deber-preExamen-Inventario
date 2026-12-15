import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class BusinessExperience {
  const BusinessExperience(
    this.label,
    this.icon,
    this.accent,
    this.emptyInventory,
  );

  final String label;
  final IconData icon;
  final Color accent;
  final String emptyInventory;

  static BusinessExperience forType(String? id) => switch (id) {
    'textil' => const BusinessExperience(
      'Textil',
      Icons.checkroom_outlined,
      brandGreen,
      'Registra tus telas, hilos o prendas.',
    ),
    'tech' => const BusinessExperience(
      'Tecnología',
      Icons.devices_other_outlined,
      glacier,
      'Registra tus equipos o accesorios.',
    ),
    'hardware' => const BusinessExperience(
      'Ferretería',
      Icons.handyman_outlined,
      warning,
      'Registra tus herramientas o materiales.',
    ),
    'food' => const BusinessExperience(
      'Restaurante',
      Icons.restaurant_outlined,
      sage,
      'Registra tus ingredientes o productos.',
    ),
    _ => const BusinessExperience(
      'Inventario',
      Icons.inventory_2_outlined,
      glacier,
      'Registra tu primer producto.',
    ),
  };

  IconData iconForCategory(String? category) {
    final label = (category ?? '').toLowerCase();
    if (label.contains('tela') || label.contains('prenda')) {
      return Icons.checkroom_outlined;
    }
    if (label.contains('hilo')) return Icons.gesture_outlined;
    if (label.contains('herramienta') || label.contains('tornillo')) {
      return Icons.handyman_outlined;
    }
    if (label.contains('celular')) return Icons.smartphone_outlined;
    if (label.contains('comput')) return Icons.computer_outlined;
    if (label.contains('bebida')) return Icons.local_cafe_outlined;
    return icon;
  }
}
