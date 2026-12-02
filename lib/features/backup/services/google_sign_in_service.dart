import 'package:google_sign_in/google_sign_in.dart';

import 'google_drive_service.dart';

class GoogleSignInService {
  const GoogleSignInService._();

  static final _auth = GoogleSignIn.instance;

  static Stream<GoogleSignInAuthenticationEvent> get authEvents =>
      _auth.authenticationEvents;

  static Future<void> initialize(String serverClientId) async {
    await _auth.initialize(serverClientId: serverClientId);
  }

  static Future<void> attemptLightweightAuthentication() async {
    await _auth.attemptLightweightAuthentication();
  }

  static Future<GoogleSignInAccount> signIn() async {
    return await _auth.authenticate(
      scopeHint: GoogleDriveService.driveScopes,
    );
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }
}
