import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;

  static final _googleSignIn = GoogleSignIn(
    forceCodeForRefreshToken: true,
    scopes: [
      'email',
      'profile',
      'https://www.googleapis.com/auth/youtube.upload',
      'https://www.googleapis.com/auth/youtube.readonly',
    ],
  );

  // ── Stream ──────────────────────────────────────────────
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static User? get currentUser => _auth.currentUser;

  // ── Sign in ─────────────────────────────────────────────
  static Future<UserCredential?> signInWithGoogle() async {
    final account = await _googleSignIn.signIn();
    if (account == null) return null;

    final gAuth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: gAuth.accessToken,
      idToken: gAuth.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  // ── Force re-authentication to get new scopes ────────────
  static Future<UserCredential?> reSignInWithGoogle() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    return signInWithGoogle();
  }

// ── Get fresh YouTube access token ──────────────────────
static Future<String?> getYouTubeAccessToken() async {
  GoogleSignInAccount? account =
      _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();

  if (account == null) account = await _googleSignIn.signIn();
  if (account == null) return null;

  // Explicitly request YouTube scopes if not already granted
  final hasAccess = await _googleSignIn.requestScopes([
    'https://www.googleapis.com/auth/youtube.upload',
    'https://www.googleapis.com/auth/youtube.readonly',
  ]);

  if (!hasAccess) return null;

  final gAuth = await account.authentication;
  return gAuth.accessToken;
}

  // ── Sign out ────────────────────────────────────────────
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}