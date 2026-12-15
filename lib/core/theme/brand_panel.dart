import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class BrandPanel extends StatelessWidget {
  const BrandPanel({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
  });

  final String title;
  final IconData icon;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [forest, brandGreen]),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFBCECD5),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: forest, size: 26),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: Colors.white),
              ),
              if (subtitle case final text?) ...[
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(color: Color(0xFFD8F2E4))),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
