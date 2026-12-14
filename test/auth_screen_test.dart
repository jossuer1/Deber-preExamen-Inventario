import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartstock_ai/app.dart';
import 'package:smartstock_ai/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TestAuthService implements AuthService {
  @override
  User? currentUser;

  @override
  Stream<User?> get userChanges => const Stream.empty();

  @override
  Future<void> signIn(String email, String password) async {
    if (password != 'prueba123') {
      throw const AuthException(
        'Invalid credentials',
        code: 'invalid_credentials',
      );
    }
    currentUser = User(
      id: 'test-user',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-12-13T00:00:00Z',
      email: email,
    );
  }

  @override
  Future<bool> signUp(String email, String password) async => false;

  @override
  Future<void> signOut() async => currentUser = null;
}

void main() {
  testWidgets('Permite reintentar el inicio de sesión y cerrar sesión', (
    tester,
  ) async {
    await tester.pumpWidget(SmartStockApp(authService: _TestAuthService()));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'prueba@example.com');
    await tester.enterText(fields.at(1), 'incorrecta');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(
      find.text('El correo o la contraseña no son correctos.'),
      findsOneWidget,
    );

    await tester.enterText(fields.at(1), 'prueba123');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Sesión iniciada'), findsOneWidget);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('Indica que el usuario debe confirmar su correo', (tester) async {
    await tester.pumpWidget(SmartStockApp(authService: _TestAuthService()));
    await tester.tap(find.text('Crear una cuenta'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'prueba@example.com');
    await tester.enterText(fields.at(1), 'prueba123');
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(
      find.text('Revisa tu correo para confirmar tu cuenta.'),
      findsOneWidget,
    );
  });
}
