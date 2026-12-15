import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class BrandPanel extends StatelessWidget {
  const BrandPanel({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.accent = brandGreen,
  });

  final String title;
  final IconData icon;
  final String? subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [elevatedSurface, forest]),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: border),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: accent, size: 26),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: ink),
              ),
              if (subtitle case final text?) ...[
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(color: mutedInk)),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
