import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/google_drive_service.dart';
import '../../information/services/database_service.dart';

class BackupProvider with ChangeNotifier {
  DateTime? _lastCreatedDate;
  bool _isLoadingLastCreatedDate = false;
  bool _isUploading = false;

  GoogleSignInAccount? _user;

  DateTime? get lastCreatedDate => _lastCreatedDate;
  bool get isLoadingLastCreatedDate => _isLoadingLastCreatedDate;
  bool get isUploadingBackup => _isUploading;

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
    _isLoadingLastCreatedDate = true;
    notifyListeners();

    try {
      await GoogleDriveService.initWithAccount(newUser);
      _lastCreatedDate = await GoogleDriveService.lastBackupCreatedDate();
    } finally {
      _isLoadingLastCreatedDate = false;
      notifyListeners();
    }
  }

  Future<void> uploadBackup() async {
    _isUploading = true;
    notifyListeners();

    try {
      final path = await DatabaseService.dbPath;
      await GoogleDriveService.uploadBackup(File(path));
      _lastCreatedDate = DateTime.now();
    } catch (e) {
      debugPrint(
        'Unexpected exception caught while creating backup: ${e.toString()}',
      );
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }
}
