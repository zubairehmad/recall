import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

  Future<void> loadLastBackupCreatedDate() async {
    if (_isLoadingLastCreatedDate) return;

    _isLoadingLastCreatedDate = true;
    _lastCreatedDate = null;
    notifyListeners();

    try {
      final date = await GoogleDriveService.lastBackupCreatedDate();
      _lastCreatedDate = date == null
          ? 'Never'
          : DateFormatter.formatDate(date);
    } finally {
      _isLoadingLastCreatedDate = false;
      notifyListeners();
    }
  }

  Future<bool> uploadBackup() async {
    if (_isUploading) return false;

    _isUploading = true;
    notifyListeners();

    try {
      final isAuthorized = await GoogleDriveService.ensureAuthorized();
      if (!isAuthorized) return false;

      final path = await DatabaseService.dbPath;
      await GoogleDriveService.uploadBackup(File(path));
      _lastCreatedDate = DateFormatter.formatDate(DateTime.now());

      return true;
    } catch (e) {
      debugPrint('Failed to created backup: ${e.toString()}');
    } finally {
      _isUploading = false;
      notifyListeners();
    }

    return false;
  }
}
