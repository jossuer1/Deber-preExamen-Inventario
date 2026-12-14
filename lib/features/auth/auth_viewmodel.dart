import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/auth_service.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._service) : _user = _service.currentUser {
    _subscription = _service.userChanges.listen(
      (user) {
        _user = user;
        if (user != null) _message = null;
        notifyListeners();
      },
      onError: (Object error) {
        _message = 'No se pudo actualizar la sesión. Inténtalo de nuevo.';
        notifyListeners();
      },
    );
  }

  final AuthService _service;
  late final StreamSubscription<User?> _subscription;
  User? _user;
  String? _message;
  bool _busy = false;
  bool _disposed = false;

  User? get user => _user;
  String? get message => _message;
  bool get busy => _busy;

  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _run(() => _service.signIn(email, password));

  Future<void> signUp(String email, String password) => _run(() async {
    if (!await _service.signUp(email, password)) {
      _message = 'Revisa tu correo para confirmar tu cuenta.';
    }
  });

  Future<void> signOut() => _run(_service.signOut);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    _message = null;
    notifyListeners();

    try {
      await action();
      _user = _service.currentUser;
    } on AuthException catch (error) {
      _message = switch (error.code) {
        'invalid_credentials' => 'El correo o la contraseña no son correctos.',
        'email_not_confirmed' => 'Confirma tu correo antes de iniciar sesión.',
        'weak_password' => 'Elige una contraseña más segura.',
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => 'Espera unos minutos y vuelve a intentar.',
        _ => 'No se pudo completar la solicitud. Inténtalo de nuevo.',
      };
    } on Exception {
      _message = 'No se pudo completar la solicitud. Inténtalo de nuevo.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
