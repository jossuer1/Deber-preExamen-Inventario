import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'services/auth_service.dart';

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
      SmartStockApp(authService: SupabaseAuthService(supabase.client.auth)),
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
