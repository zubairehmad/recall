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

class BackupProvider with ChangeNotifier {
  String? _lastCreatedDate;
  late String _lastRestoredDate;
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

  BackupProvider() {
    final date = SharedPrefService.getLastBackupRestored();
    _lastRestoredDate = date == null ? 'Never' : DateFormatter.formatDate(date);
  }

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

    if (isAuthorized) {
      await loadLastBackupCreatedDate();
    } else {
      _lastCreatedDate = 'Permisssion not granted.';
      _backupExists = false;
      notifyListeners();
    }
  }

  /// Attempts to load the last backup created date.
  ///
  /// Returns `null` if successful, otherwise an error code is returned. If last backup
  /// date is already being loaded/refreshed, this returns `null`.
  ///
  /// Following error codes can be returned:
  /// - **not-authorized**: When the app has no permission to access user's google drive.
  /// - **authorization-expired**: When the current authorization tokens are expired/invalidated.
  /// - **network-error**: When there is an internet/connectivity issue.
  /// - **unknown-error**: When an unexpected error occurs.
  Future<String?> loadLastBackupCreatedDate() async {
    if (_isLoadingLastCreatedDate) return null;

    if (!GoogleDriveService.isAuthorized) {
      return 'not-authorized';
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

      return null;
    } on SocketException {
      return 'network-error';
    } on http.ClientException {
      return 'network-error';
    } on TlsException {
      return 'network-error';
    } on AuthorizationExpiredException {
      _lastCreatedDate = _lastCreatedDate ?? 'Permisssion not granted.';
      return 'authorization-expired';
    } catch (e) {
      debugPrint('Failed to load last backup created date: ${e.toString()}');
    } finally {
      _lastCreatedDate = _lastCreatedDate ?? prevValue;
      _isLoadingLastCreatedDate = false;
      notifyListeners();
    }

    return 'unknown-error';
  }

  /// Attempts to create/overwrite the backup.
  ///
  /// It returns `null` on success. If an upload is already in progress, it also returns
  /// `null`.
  ///
  /// In case of failure, following error codes can be returned:
  /// - **not-authorized**: When the app has no permission to access user's google drive.
  /// - **authorization-expired**: When the current authorization tokens are expired/invalidated.
  /// - **network-error**: When there is an internet/connectivity issue.
  /// - **unknown-error**: When an unexpected error occurs.
  Future<String?> uploadBackup() async {
    if (_isUploading) return null;

    _isUploading = true;
    notifyListeners();

    try {
      final isAuthorized = await GoogleDriveService.ensureAuthorized();
      if (!isAuthorized) return 'not-authorized';

      final path = await DatabaseService.dbPath;
      await GoogleDriveService.uploadBackup(File(path));
      _lastCreatedDate = DateFormatter.formatDate(DateTime.now());
      _backupExists = true;

      return null;
    } on SocketException {
      return 'network-error';
    } on http.ClientException {
      return 'network-error';
    } on TlsException {
      return 'network-error';
    } on AuthorizationExpiredException {
      _lastCreatedDate = _lastCreatedDate ?? 'Permisssion not granted.';
      return 'authorization-expired';
    } catch (e) {
      debugPrint('Failed to created backup: ${e.toString()}');
    } finally {
      _isUploading = false;
      notifyListeners();
    }

    return 'unknown-error';
  }

  /// Attempts to restore the backup.
  ///
  /// In case of success, it returns `null`. If a restoration is already in progress
  /// then this method also returns `null`.
  ///
  /// Returns following error codes in case of failure:
  /// - **no-backup-exists**: When there is no backup present.
  /// - **corrupt-backup**: When the backup is corrupted.
  /// - **restore-failed**: When the backup restoration fails due to db-related error.
  /// - **network-error**: When there is an internet/connectivity issue.
  /// - **authorization-expired**: When the current authorization tokens are expired/invalidated.
  /// - **unknown-error**: When an unexpected error occurs.
  Future<String?> restoreBackup({
    required BackupRestoreStrategy strategy,
    required InformationProvider infoProvider,
  }) async {
    if (_isRestoring) return null;

    _isRestoring = true;
    notifyListeners();

    final dbPath = await DatabaseService.dbPath;
    final backupDbDir = File(dbPath).parent;
    final backupDbName = "recall_restore.db";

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
        return 'no-backup-exists';
      }

      final res = await switch (strategy) {
        BackupRestoreStrategy.replace => DatabaseService.replaceDatabase(
          dbFile,
        ),
        BackupRestoreStrategy.merge => DatabaseService.mergeDatabase(dbFile),
      };

      if (res != null) {
        return res == 'invalid-database' ? 'corrupt-backup' : 'restore-failed';
      }

      // re-initialize with new database
      await infoProvider.initialize();

      final now = DateTime.now();
      await SharedPrefService.setLastBackupRestored(now);
      _lastRestoredDate = DateFormatter.formatDate(now);

      return null;
    } on SocketException {
      return 'network-error';
    } on http.ClientException {
      return 'network-error';
    } on TlsException {
      return 'network-error';
    } on AuthorizationExpiredException {
      return 'authorization-expired';
    } catch (e) {
      debugPrint('Failed to restore backup: ${e.toString()}');
    } finally {
      cleanupRestore();
      _isRestoring = false;
      notifyListeners();
    }

    return 'unknown-error';
  }

  /// Ensures that app is authorized to access user's google drive.
  ///
  /// Returns `null` on success. If an authorization attempt is already in progress,
  /// it returns `null` as well.
  ///
  /// Following error codes can be returned in case of error:
  /// - **process-interrupted**: When user cancels the authorization or something interupts it.
  /// - **network-error**: When there is an internet/connectivity issue.
  /// - **unknown-error**: When an unexpected error occurs.
  Future<String?> ensureAuthorized() async {
    if (isAuthorized || _isAuthorizationInProcess) {
      return null;
    }

    _isAuthorizationInProcess = true;
    notifyListeners();

    try {
      final isAuthorized = await GoogleDriveService.ensureAuthorized();

      if (isAuthorized) {
        loadLastBackupCreatedDate();
        return null;
      }

      return 'process-interrupted';
    } on SocketException {
      return 'network-error';
    } on http.ClientException {
      return 'network-error';
    } on TlsException {
      return 'network-error';
    } on GoogleSignInException catch (e) {
      final desc = e.description?.toLowerCase() ?? '';
      if (desc.contains('network error')) {
        return 'network-error';
      }
      return 'unknown-error';
    } catch (e) {
      debugPrint('Failed to ensure authorization: $e');
      return 'unknown error';
    } finally {
      _isAuthorizationInProcess = false;
      notifyListeners();
    }
  }
}
