import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:fintrack/core/config/env.dart';

class AuthService {
  final SupabaseClient? _supabase;
  bool _googleSignInInitialized = false;

  AuthService({SupabaseClient? supabase}) : _supabase = supabase;

  User? get currentUser => _supabase?.auth.currentUser;
  Session? get currentSession => _supabase?.auth.currentSession;
  Stream<AuthState> get authStateChanges =>
      _supabase?.auth.onAuthStateChange ?? const Stream.empty();

  Future<void> _ensureGoogleSignInInitialized() async {
    if (!_googleSignInInitialized) {
      try {
        await GoogleSignIn.instance.initialize(
          clientId: Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
          serverClientId: Env.googleWebClientId.isEmpty ? null : Env.googleWebClientId,
        );
        _googleSignInInitialized = true;
      } catch (e) {
        // Already initialized or platform error
        _googleSignInInitialized = true; 
      }
    }
  }

  Future<void> signInWithGoogle() async {
    final supabase = _supabase;
    if (supabase == null) {
      throw Exception('Cloud authentication is not configured for this build.');
    }
    await _ensureGoogleSignInInitialized();
    
    final googleUser = await GoogleSignIn.instance.authenticate();
    
    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;

    if (idToken == null) {
      throw Exception('No ID Token found.');
    }

    await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  }

  Future<void> signOut() async {
    await _supabase?.auth.signOut();
    try {
      await _ensureGoogleSignInInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
