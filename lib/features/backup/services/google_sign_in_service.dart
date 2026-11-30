import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInService {
  const GoogleSignInService._();

  static final _auth = GoogleSignIn.instance;

  static Future<void> initialize(String serverClientId) async {
    await _auth.initialize(serverClientId: serverClientId);
  }
}
