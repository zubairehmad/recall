import 'package:flutter_dotenv/flutter_dotenv.dart';

class GoogleConfig {
  const GoogleConfig._();

  /// The client id of the web application registered on google cloud.
  ///
  /// This is used because the `google_sign_in` package says it must be provided on android.
  static final serverClientId = dotenv.env['GOOGLE_SERVER_CLIENT_ID']!;
}
