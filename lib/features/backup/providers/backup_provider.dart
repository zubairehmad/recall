import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;

import '../../../core/services/shared_pref_service.dart';
import '../services/google_drive_service.dart';
import '../../information/services/database_service.dart';
import '../../information/providers/information_provider.dart';
import '../../../core/utils/date_formatter.dart';

enum BackupRestoreStrategy {
  replace,
  merge,
}

enum BackupErrorCode {
  notAuthorized,
  authorizationExpired,
  authorizationInterrupted,
  noBackup,
  corruptBackup,
  restoreFailed,
  networkError,
  unknownError,
}

class BackupProvider with ChangeNotifier {
  String? _lastCreatedDate;
  String _lastRestoredDate = 'Never';
  bool _isLoadingLastCreatedDate = false;
  bool _isAuthorizationInProcess = false;
  bool _isUploading = false;
  bool _isRestoring = false;
  bool _backupExists = false;

  GoogleSignInAccount? _user;

  String get lastCreatedDate => _lastCreatedDate ?? 'Not loaded yet.';
  String get lastRestoredDate => _lastRestoredDate;
  bool get isLoadingLastCreatedDate => _isLoadingLastCreatedDate;
  bool get isUploadingBackup => _isUploading;
  bool get isRestoringBackup => _isRestoring;
  bool get allowReloadLastCreatedDate =>
      !_isLoadingLastCreatedDate && GoogleDriveService.isAuthorized;
  bool get isAuthorized => GoogleDriveService.isAuthorized;
  bool get backupExists => _backupExists;

  /// This only tracks the authorization process that is explicitly called by
  /// using the [ensureAuthorized] method of this provider class.
  bool get isAuthorizationInProcess => _isAuthorizationInProcess;

  void updateAuthUser(GoogleSignInAccount? newUser) {
    if (_user?.id == newUser?.id) return;

    _user = newUser;

    if (newUser != null) {
      _handleUserChange(newUser);
    } else {
      GoogleDriveService.dispose();
      _lastCreatedDate = null;
      _isLoadingLastCreatedDate = false;
      notifyListeners();
    }
  }

  Future<void> _handleUserChange(GoogleSignInAccount newUser) async {
    final isAuthorized = await GoogleDriveService.initWithAccount(newUser);

    final lastRestored = SharedPrefService.getLastBackupRestored(newUser.id);
    _lastRestoredDate = lastRestored == null
        ? 'Never'
        : DateFormatter.formatDate(lastRestored);

    if (isAuthorized) {
      await loadLastBackupCreatedDate();
    } else {
      _lastCreatedDate = 'Permisssion not granted.';
      _lastRestoredDate = 'Never';
      _backupExists = false;
      notifyListeners();
    }
  }

  /// Attempts to load the last backup created date.
  ///
  /// If last backup date is already being loaded/refreshed, this returns without
  /// throwing any exception.
  ///
  /// [BackupProviderException] is thrown in case of error with follow error codes:
  /// - **notAuthorized**: When the app has no permission to access user's google drive.
  /// - **authorizationExpired**: When the current authorization tokens are expired/invalidated.
  /// - **networkError**: When there is an internet/connectivity issue.
  /// - **unknownError**: When an unexpected error occurs.
  Future<void> loadLastBackupCreatedDate() async {
    if (_isLoadingLastCreatedDate) return;

    if (!GoogleDriveService.isAuthorized) {
      throw BackupProviderException(
        BackupErrorCode.notAuthorized,
        'Google drive permissions are required to load last backup created date.',
      );
    }

    final prevValue = _lastCreatedDate;

    _isLoadingLastCreatedDate = true;
    _lastCreatedDate = null;
    notifyListeners();

    try {
      final date = await GoogleDriveService.lastBackupCreatedDate();

      if (date == null) {
        _lastCreatedDate = 'Never';
        _backupExists = false;
      } else {
        _lastCreatedDate = DateFormatter.formatDate(date);
        _backupExists = true;
      }
    } on AuthorizationExpiredException {
      _lastCreatedDate = prevValue ?? 'Permisssion not granted.';
      throw BackupProviderException(
        BackupErrorCode.authorizationExpired,
        "Google drive authorization expired. You'll have to authorize the app again.",
      );
    } catch (e) {
      if (e is SocketException ||
          e is http.ClientException ||
          e is TlsException) {
        throw BackupProviderException(
          BackupErrorCode.networkError,
          "Failed to load last backup created date because of internet connectivity issue.",
        );
      }
      debugPrint('Failed to load last backup created date: ${e.toString()}');

      throw BackupProviderException(
        BackupErrorCode.unknownError,
        "An unexpected error occurred. Failed to load last backup created date.",
      );
    } finally {
      _lastCreatedDate = _lastCreatedDate ?? prevValue;
      _isLoadingLastCreatedDate = false;
      notifyListeners();
    }
  }

  /// Attempts to create/overwrite the backup.
  ///
  /// If an upload is already in progress, it returns without throwing any exception.
  ///
  /// [BackupProviderException] is thrown in case of error with follow error codes:
  /// - **notAuthorized**: When the app has no permission to access user's google drive.
  /// - **authorizationExpired**: When the current authorization tokens are expired/invalidated.
  /// - **networkError**: When there is an internet/connectivity issue.
  /// - **unknownError**: When an unexpected error occurs.
  Future<void> uploadBackup() async {
    if (_isUploading) return;

    _isUploading = true;
    notifyListeners();

    try {
      final isAuthorized = await GoogleDriveService.ensureAuthorized();
      if (!isAuthorized) {
        throw BackupProviderException(
          BackupErrorCode.notAuthorized,
          'The app lacks the permissions to create backup on your google drive.',
        );
      }

      final path = await DatabaseService.dbPath;
      await GoogleDriveService.uploadBackup(File(path));
      _backupExists = true;
      _lastCreatedDate = DateFormatter.formatDate(DateTime.now());
    } on BackupProviderException {
      rethrow;
    } on AuthorizationExpiredException {
      _lastCreatedDate = _lastCreatedDate ?? 'Permisssion not granted.';
      throw BackupProviderException(
        BackupErrorCode.authorizationExpired,
        "Google drive authorization expired. You'll have to authorize the app again.",
      );
    } catch (e) {
      if (e is SocketException ||
          e is http.ClientException ||
          e is TlsException) {
        throw BackupProviderException(
          BackupErrorCode.networkError,
          'Failed to upload backup. Please check your internet connection.',
        );
      }

      debugPrint('Failed to upload backup: ${e.toString()}');

      throw BackupProviderException(
        BackupErrorCode.unknownError,
        'Unexpected error occurred. Failed to upload the backup.',
      );
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }

  /// Attempts to restore the backup.
  ///
  /// If a restoration is already in progress then it returns without any error.
  ///
  /// [BackupProviderException] is thrown in case of error with follow error codes:
  /// - **noBackup**: When there is no backup present.
  /// - **corruptBackup**: When the backup is corrupted.
  /// - **restoreFailed**: When the backup restoration fails due to db-related error.
  /// - **networkError**: When there is an internet/connectivity issue.
  /// - **authorizationExpired**: When the current authorization tokens are expired/invalidated.
  /// - **unknownError**: When an unexpected error occurs.
  Future<void> restoreBackup({
    required BackupRestoreStrategy strategy,
    required InformationProvider infoProvider,
  }) async {
    if (_isRestoring) return;

    _isRestoring = true;
    notifyListeners();

    late final String dbPath;
    late final Directory backupDbDir;
    late final String backupDbName;

    void cleanupRestore() {
      try {
        final dbFile = File("${backupDbDir.path}/$backupDbName");
        if (dbFile.existsSync()) {
          dbFile.deleteSync();
        }
      } catch (e) {
        debugPrint('Cleanup failed : ${e.toString()}');
      }
    }

    try {
      dbPath = await DatabaseService.dbPath;
      backupDbDir = File(dbPath).parent;
      backupDbName = "recall_restore.db";

      final dbFile = await GoogleDriveService.downloadBackup(
        dir: backupDbDir,
        fileName: backupDbName,
      );

      if (dbFile == null) {
        if (_lastCreatedDate != 'Never') {
          _lastCreatedDate = 'Never';
          _backupExists = false;
          notifyListeners();
        }
        throw BackupProviderException(
          BackupErrorCode.noBackup,
          'No backup file exists on your google drive. Cannot restore backup.',
        );
      }

      final res = await switch (strategy) {
        BackupRestoreStrategy.replace => DatabaseService.replaceDatabase(
          dbFile,
        ),
        BackupRestoreStrategy.merge => DatabaseService.mergeDatabase(dbFile),
      };

      if (res != null) {
        if (res == 'invalid-database') {
          throw BackupProviderException(
            BackupErrorCode.corruptBackup,
            'The backup file is corrupted. Cannot restore backup.',
          );
        } else {
          throw BackupProviderException(
            BackupErrorCode.restoreFailed,
            'An unexpected error related to database occurred while restoring backup.',
          );
        }
      }

      // re-initialize with new database
      await infoProvider.initialize(preserveFilters: true);

      final now = DateTime.now();
      await SharedPrefService.setLastBackupRestored(
        accId: _user!.id,
        lastBackupRestored: now,
        clearOthers: strategy == BackupRestoreStrategy.replace,
      );
      _lastRestoredDate = DateFormatter.formatDate(now);
    } on BackupProviderException {
      rethrow;
    } on AuthorizationExpiredException {
      throw BackupProviderException(
        BackupErrorCode.authorizationExpired,
        "Google drive authorization expired. You'll have to authorize the app again.",
      );
    } catch (e) {
      if (e is SocketException ||
          e is http.ClientException ||
          e is TlsException) {
        throw BackupProviderException(
          BackupErrorCode.networkError,
          'Failed to restore backup. Please check your internet connection.',
        );
      }

      debugPrint('Failed to restore backup: ${e.toString()}');

      throw BackupProviderException(
        BackupErrorCode.unknownError,
        'An unexpected error occurred while restoring backup.',
      );
    } finally {
      cleanupRestore();
      _isRestoring = false;
      notifyListeners();
    }
  }

  /// Ensures that app is authorized to access user's google drive.
  ///
  /// If an authorization attempt is already in progress, it returns without any error.
  ///
  /// [BackupProviderException] is thrown in case of error with follow error codes:
  /// - **authorizationInterupted**: When user cancels the authorization or something interrupts it.
  /// - **networkError**: When there is an internet/connectivity issue.
  /// - **unknownError**: When an unexpected error occurs.
  Future<void> ensureAuthorized() async {
    if (isAuthorized || _isAuthorizationInProcess) return;

    _isAuthorizationInProcess = true;
    notifyListeners();

    try {
      final isAuthorized = await GoogleDriveService.ensureAuthorized();

      if (!isAuthorized) {
        throw BackupProviderException(
          BackupErrorCode.authorizationInterrupted,
          'Authorization was cancelled or interrupted.',
        );
      }

      await loadLastBackupCreatedDate();
    } on BackupProviderException {
      rethrow;
    } catch (e) {
      if (e is SocketException ||
          e is http.ClientException ||
          e is TlsException ||
          (e is GoogleSignInException &&
              (e.description?.contains('network error') ?? false))) {
        throw BackupProviderException(
          BackupErrorCode.networkError,
          'Authorization failed. Please check your internet connection',
        );
      }
      debugPrint('Failed to ensure authorization: $e');
      throw BackupProviderException(
        BackupErrorCode.unknownError,
        'An unexpected error occurred during authorization.',
      );
    } finally {
      _isAuthorizationInProcess = false;
      notifyListeners();
    }
  }
}

class BackupProviderException implements Exception {
  final BackupErrorCode code;
  final String message;

  const BackupProviderException(this.code, this.message);

  @override
  String toString() =>
      "BackupProviderException: ${code.toString()}${message.isEmpty ? '' : ' - $message'}";
}
