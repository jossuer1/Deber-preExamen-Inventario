import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_viewmodel.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/onboarding/screens/welcome_screen.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/business_service.dart';
import 'services/inventory_service.dart';
import 'services/supplier_service.dart';

class SmartStockApp extends StatelessWidget {
  const SmartStockApp({
    super.key,
    this.authService,
    this.businessService,
    this.inventoryService,
    this.aiService,
    this.supplierService,
    this.configurationMessage,
  });

  final AuthService? authService;
  final BusinessService? businessService;
  final InventoryService? inventoryService;
  final AIService? aiService;
  final SupplierService? supplierService;
  final String? configurationMessage;

  @override
  Widget build(BuildContext context) {
    final service = authService;
    return MultiProvider(
      providers: [
        Provider<AIService?>.value(value: aiService),
        Provider<SupplierService?>.value(value: supplierService),
      ],
      child: MaterialApp(
        title: 'SmartStock AI',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: service == null
            ? WelcomeScreen(configurationMessage: configurationMessage)
            : ChangeNotifierProvider(
                create: (_) => AuthViewModel(service),
                child: AuthScreen(
                  businessService: businessService,
                  inventoryService: inventoryService,
                ),
              ),
      ),
    );
  }
}
