import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/smartstock_mark.dart';
import '../../../services/business_service.dart';
import '../../../services/inventory_service.dart';
import '../../onboarding/business_viewmodel.dart';
import '../../onboarding/screens/business_setup.dart';
import '../auth_viewmodel.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key, this.businessService, this.inventoryService});

  final BusinessService? businessService;
  final InventoryService? inventoryService;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.user;
    final service = businessService;
    if (user != null && service != null && inventoryService != null) {
      return ChangeNotifierProvider(
        key: ValueKey(user.id),
        create: (_) => BusinessViewModel(service, user.id)..load(),
        child: BusinessSetup(
          inventoryService: inventoryService,
          fullScreen: true,
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: user == null ? 460 : 660),
              child: user == null
                  ? const _AuthForm()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (service != null)
                          ChangeNotifierProvider(
                            key: ValueKey(user.id),
                            create: (_) =>
                                BusinessViewModel(service, user.id)..load(),
                            child: BusinessSetup(
                              inventoryService: inventoryService,
                            ),
                          )
                        else ...[
                          Text(
                            'Sesión iniciada',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          if (user.email case final email?) Text(email),
                        ],
                        const SizedBox(height: 24),
                        OutlinedButton(
                          onPressed: auth.busy ? null : auth.signOut,
                          child: Text(
                            auth.busy ? 'Cerrando sesión…' : 'Cerrar sesión',
                          ),
                        ),
                        if (auth.message case final message?)
                          _AuthMessage(message),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false;
  bool _showPassword = false;

  void _submit(AuthViewModel auth) {
    if (auth.busy || !_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    if (_registering) {
      auth.signUp(email, _password.text);
    } else {
      auth.signIn(email, _password.text);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                SmartStockMark(size: 46),
                SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: 'smartstock',
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                        children: [
                          TextSpan(
                            text: '.',
                            style: TextStyle(color: brandGreen),
                          ),
                        ],
                      ),
                      semanticsLabel: 'SmartStock AI',
                    ),
                    Text(
                      'INTELLIGENT INVENTORY',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.6,
                        color: mutedInk,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              _registering
                  ? 'Crea tu cuenta'
                  : 'Tu negocio.\nOtra perspectiva.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Organiza tu inventario y encuentra nuevas ideas con IA.',
              style: TextStyle(color: mutedInk),
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _email,
              enabled: !auth.busy,
              autofillHints: const [AutofillHints.email],
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                  return 'Ingresa un correo válido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !auth.busy,
              autofillHints: [
                _registering
                    ? AutofillHints.newPassword
                    : AutofillHints.password,
              ],
              obscureText: !_showPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(auth),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _showPassword
                      ? 'Ocultar contraseña'
                      : 'Mostrar contraseña',
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (value) {
                final password = value ?? '';
                if (password.isEmpty) return 'Ingresa tu contraseña.';
                if (_registering && password.length < 6) {
                  return 'Usa al menos 6 caracteres.';
                }
                return null;
              },
            ),
            if (auth.message case final message?) _AuthMessage(message),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: auth.busy ? null : () => _submit(auth),
              child: Text(
                auth.busy
                    ? 'Un momento…'
                    : _registering
                    ? 'Crear cuenta'
                    : 'Iniciar sesión',
              ),
            ),
            TextButton(
              onPressed: auth.busy
                  ? null
                  : () {
                      setState(() => _registering = !_registering);
                      auth.clearMessage();
                    },
              child: Text(
                _registering ? 'Ya tengo cuenta' : 'Crear una cuenta',
              ),
            ),
            if (!_registering) ...[
              const Divider(height: 24),
              const Row(
                children: [
                  Expanded(
                    child: _LoginFeature(
                      Icons.inventory_2_outlined,
                      'Inventario',
                    ),
                  ),
                  Expanded(
                    child: _LoginFeature(Icons.auto_awesome_outlined, 'IA'),
                  ),
                  Expanded(
                    child: _LoginFeature(
                      Icons.local_shipping_outlined,
                      'Proveedores',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoginFeature extends StatelessWidget {
  const _LoginFeature(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 4,
    children: [
      Icon(icon, size: 18, color: glacier),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11, color: mutedInk),
      ),
    ],
  );
}

class _AuthMessage extends StatelessWidget {
  const _AuthMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(liveRegion: true, child: Text(message)),
  );
}
