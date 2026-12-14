import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_viewmodel.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/onboarding/screens/welcome_screen.dart';
import 'services/auth_service.dart';

class SmartStockApp extends StatelessWidget {
  const SmartStockApp({super.key, this.authService, this.configurationMessage});

  final AuthService? authService;
  final String? configurationMessage;

  @override
  Widget build(BuildContext context) {
    final service = authService;
    return MaterialApp(
      title: 'SmartStock AI',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: service == null
          ? WelcomeScreen(configurationMessage: configurationMessage)
          : ChangeNotifierProvider(
              create: (_) => AuthViewModel(service),
              child: const AuthScreen(),
            ),
    );
  }
}
