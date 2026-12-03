import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart' as auth;

class GoogleDriveService {
  const GoogleDriveService._();

  static GoogleSignInAccount? _currUser;
  static auth.AuthClient? _authClient;
  static drive.DriveApi? _driveApi;

  static bool get isAuthorized => _authClient != null && _driveApi != null;

  static const driveScopes = [
    'https://www.googleapis.com/auth/drive.appdata',
  ];

  static const _backupFileName = 'recall_backup.db';

  /// Initializes the service with new user.
  ///
  /// If the current user is passed again then it does nothing, it automatically disposes
  /// any older authenticated user (if any).
  ///
  /// It returns whether the user granted permissions to allow app to connect
  /// to their Google Drive to store/retrieve the backup.
  static Future<bool> initWithAccount(GoogleSignInAccount user) async {
    if (_currUser?.id == user.id) return isAuthorized;

    dispose();

    _currUser = user;
    final authorization = await user.authorizationClient.authorizationForScopes(
      driveScopes,
    );

    if (authorization == null) return false;

    _authClient = authorization.authClient(scopes: driveScopes);
    _driveApi = drive.DriveApi(_authClient!);

    return true;
  }

  /// Ensures that the app is authoized to use the google drive API. If user hasn't
  /// granted any permissions then it asks for granting the permissions.
  ///
  /// Returns whether the app is authorized to use google drive or not.
  static Future<bool> ensureAuthorized() async {
    if (isAuthorized) return true;

    try {
      final authorization = await _currUser!.authorizationClient
          .authorizeScopes(driveScopes);

      _authClient = authorization.authClient(scopes: driveScopes);
      _driveApi = drive.DriveApi(_authClient!);

      return true;
    } on GoogleSignInException catch (e) {
      final description = e.description?.toLowerCase();

      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted ||
          (description?.contains('cancelled by user') ?? false)) {
        return false;
      }

      rethrow;
    }
  }

  /// Disposes the current google drive connection (if any).
  ///
  /// It can be safely called multiple times.
  static void dispose() {
    _authClient?.close();

    _authClient = null;
    _driveApi = null;
    _currUser = null;
  }

  static Future<void> _handleInvalidatedToken() async {
    if (_authClient == null || _currUser == null) return;

    final accessToken = _authClient!.credentials.accessToken.data;
    await _currUser!.authorizationClient.clearAuthorizationToken(
      accessToken: accessToken,
    );

    _authClient?.close();
    _authClient = null;
    _driveApi = null;
  }

  static Future<T> _handleDriveErrors<T>(
    Future<T> Function() request,
  ) async {
    try {
      return await request();
    } on auth.AccessDeniedException {
      await _handleInvalidatedToken();
      throw AuthorizationExpiredException();
    }
  }

  static Future<drive.File?> _getBackupFile() async {
    final res = await _driveApi!.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      pageSize: 1,
      $fields: 'files(id,modifiedTime)',
    );

    return res.files?.firstOrNull;
  }

  static Future<DateTime?> lastBackupCreatedDate() => _handleDriveErrors(
    () async {
      if (!isAuthorized) {
        throw StateError(
          'User must be authorized before attempting to get last backup created date.',
        );
      }

      return (await _getBackupFile())?.modifiedTime?.toLocal();
    },
  );

  static Future<String> uploadBackup(File backupFile) => _handleDriveErrors(
    () async {
      if (!isAuthorized) {
        throw StateError(
          'User must be authorized before attempting to create backup.',
        );
      }

      final driveApi = _driveApi!;

      final media = drive.Media(
        backupFile.openRead(),
        await backupFile.length(),
      );

      final driveBackupFile = await _getBackupFile();

      if (driveBackupFile != null) {
        final updatedFile = await driveApi.files.update(
          drive.File(),
          driveBackupFile.id!,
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
    },
  );

  static Future<File?> downloadBackup({
    required Directory dir,
    String fileName = 'recall_restore.db',
  }) => _handleDriveErrors(
    () async {
      if (!isAuthorized) {
        throw StateError(
          'User must be authorized before attempting to download backup.',
        );
      }

      final driveApi = _driveApi!;
      final backupFile = await _getBackupFile();

      if (backupFile == null) return null;

      final response = await driveApi.files.get(
        backupFile.id!,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );

      if (response is! drive.Media) {
        throw StateError('Unexpected response while downloading backup.');
      }

      final file = File('${dir.path}/$fileName');

      await file.parent.create(recursive: true);
      await response.stream.pipe(file.openWrite());

      return file;
    },
  );
}

/// This is thrown when a drive operation fails because of authorization
/// token being expired.
class AuthorizationExpiredException implements Exception {
  const AuthorizationExpiredException();
}
