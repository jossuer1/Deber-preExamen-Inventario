import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/business_service.dart';
import 'services/inventory_service.dart';
import 'services/supplier_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.hasSupabase) {
    runApp(
      const SmartStockApp(
        configurationMessage: 'Configura Supabase para iniciar sesión.',
      ),
    );
    return;
  }

  try {
    final supabase = await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseKey,
      debug: false,
    );
    runApp(
      SmartStockApp(
        authService: SupabaseAuthService(supabase.client.auth),
        businessService: SupabaseBusinessService(supabase.client),
        inventoryService: InventoryService(supabase.client),
        aiService: AIService(supabase.client),
        supplierService: SupplierService(supabase.client),
      ),
    );
  } on Exception {
    runApp(
      const SmartStockApp(
        configurationMessage:
            'No se pudo conectar con Supabase. Revisa la configuración.',
      ),
    );
  }
}
