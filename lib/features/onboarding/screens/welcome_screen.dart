import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand_panel.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.configurationMessage});

  final String? configurationMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandPanel(
                    title: 'SmartStock AI',
                    subtitle: 'Tu negocio, bajo control',
                    icon: Icons.inventory_2_outlined,
                  ),
                  if (configurationMessage case final message?) ...[
                    const SizedBox(height: 16),
                    Text(message, textAlign: TextAlign.center),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
