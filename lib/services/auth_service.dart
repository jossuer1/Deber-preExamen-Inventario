import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class AuthService {
  User? get currentUser;
  Stream<User?> get userChanges;

  Future<void> signIn(String email, String password);
  Future<bool> signUp(String email, String password);
  Future<void> signOut();
}

class SupabaseAuthService implements AuthService {
  const SupabaseAuthService(this._auth);

  final GoTrueClient _auth;

  @override
  User? get currentUser => _auth.currentSession?.user;

  @override
  Stream<User?> get userChanges =>
      _auth.onAuthStateChange.map((state) => state.session?.user);

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> signUp(String email, String password) async {
    final response = await _auth.signUp(email: email, password: password);
    return response.session != null;
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
