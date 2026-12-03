import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

import 'core/config/google_config.dart';
import 'features/information/services/database_service.dart';
import 'features/backup/services/google_sign_in_service.dart';
import 'features/backup/services/shared_pref_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (defaultTargetPlatform == TargetPlatform.linux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final directory = await getApplicationSupportDirectory();
    await databaseFactory.setDatabasesPath("$directory/databases");
  }
  await dotenv.load();

  await DatabaseService.init();
  await SharedPrefService.initialize();
  await GoogleSignInService.initialize(GoogleConfig.serverClientId);

  runApp(const MyApp());
}
