import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart' as auth show AuthClient;

class GoogleDriveService {
  const GoogleDriveService._();

  static auth.AuthClient? _authClient;
  static drive.DriveApi? _driveApi;

  static const _scopes = [
    'https://www.googleapis.com/auth/drive.appdata',
  ];

  static const _backupFileName = 'recall_backup.db';

  static Future<void> initWithAccount(GoogleSignInAccount user) async {
    dispose();

    final authorization =
        await user.authorizationClient.authorizationForScopes(_scopes) ??
        await user.authorizationClient.authorizeScopes(_scopes);

    _authClient = authorization.authClient(scopes: _scopes);
    _driveApi = drive.DriveApi(_authClient!);
  }

  static void dispose() {
    _authClient?.close();

    _authClient = null;
    _driveApi = null;
  }

  static Future<DateTime?> lastBackupCreatedDate() async {
    if (_driveApi == null || _authClient == null) {
      throw StateError(
        'lastBackupCreatedDate called without initializing first!',
      );
    }

    final res = await _driveApi!.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      pageSize: 1,
      $fields: 'files(id,modifiedTime)',
    );

    return res.files?.first.modifiedTime?.toLocal();
  }

  static Future<String> uploadBackup(File backupFile) async {
    if (_driveApi == null || _authClient == null) {
      throw StateError('uploadBackup called without initializing first!');
    }

    final driveApi = _driveApi!;

    final res = await driveApi.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      pageSize: 1,
      $fields: 'files(id,name)',
    );

    final media = drive.Media(
      backupFile.openRead(),
      await backupFile.length(),
    );

    final files = res.files;

    if (files != null && files.isNotEmpty) {
      final fileId = files.first.id!;

      final updatedFile = await driveApi.files.update(
        drive.File(),
        fileId,
        uploadMedia: media,
      );

      return updatedFile.id!;
    }

    final newFile = await driveApi.files.create(
      drive.File()
        ..name = _backupFileName
        ..parents = ['appDataFolder'],
      uploadMedia: media,
    );

    return newFile.id!;
  }
}
