import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/onboarding/screens/welcome_screen.dart';

class SmartStockApp extends StatelessWidget {
  const SmartStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartStock AI',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const WelcomeScreen(),
    );
  }
}
