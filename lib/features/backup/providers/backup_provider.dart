import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;

import '../services/google_drive_service.dart';
import '../../information/services/database_service.dart';
import '../../../core/utils/date_formatter.dart';

class BackupProvider with ChangeNotifier {
  String? _lastCreatedDate;
  bool _isLoadingLastCreatedDate = false;
  bool _isUploading = false;

  GoogleSignInAccount? _user;

  String get lastCreatedDate => _lastCreatedDate ?? 'Not loaded yet.';
  bool get isLoadingLastCreatedDate => _isLoadingLastCreatedDate;
  bool get isUploadingBackup => _isUploading;
  bool get allowReloadLastCreatedDate => GoogleDriveService.isAuthorized;

  /// This doesn't ensure that the backup always exist. If the last backup created date
  /// isn't loaded yet, then it will say that no backup exists.
  bool get backupExists => _lastCreatedDate != 'Never';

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
      _lastCreatedDate = date == null
          ? 'Never'
          : DateFormatter.formatDate(date);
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
}
