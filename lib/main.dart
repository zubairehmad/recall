import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/config/google_config.dart';
import 'features/information/services/database_service.dart';
import 'features/backup/services/google_sign_in_service.dart';
import 'core/services/shared_pref_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load();

  await DatabaseService.init();
  await SharedPrefService.initialize();
  await GoogleSignInService.initialize(GoogleConfig.serverClientId);

  runApp(const MyApp());
}
