import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/google_sign_in_service.dart';

enum AuthErrorCode {
  cancelled,
  interrupted,
  configuration,
  network,
  unknown,
}

class AuthProvider with ChangeNotifier {
  AuthErrorCode? _errorCode;
  GoogleSignInAccount? _user;
  bool _isLoading = true;

  bool get isLoggedIn => _user != null;
  GoogleSignInAccount? get user => _user;
  AuthErrorCode? get errorCode => _errorCode;

  /// Whenever a sign-in or sign-out is attempted this flag is set to represent it. Its preffered
  /// over using custom state.
  bool get isLoading => _isLoading;

  late final StreamSubscription<GoogleSignInAuthenticationEvent>
  _authSubscription;

  void _debugLog(String s) {
    debugPrint('[AuthProvider] $s');
  }

  AuthProvider() {
    _authSubscription = GoogleSignInService.authEvents.listen(
      _onAuthenticationEvent,
      onError: _onAuthenticationError,
    );

    _restoreSession();
  }

  AuthErrorCode _translateException(Object e) {
    if (e is GoogleSignInException) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
          final desc = e.description?.toLowerCase() ?? '';

          if (desc.contains('account reauth failed')) {
            // This one happens to come when i try to select an account with my wifi/internet
            // turned off. So I am returning network error in this case.
            return AuthErrorCode.network;
          }

          return AuthErrorCode.cancelled;
        case GoogleSignInExceptionCode.interrupted:
          return AuthErrorCode.interrupted;
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          _debugLog(
            'A GoogleSignInException related to misconfiguration caught, description: ${e.description}',
          );
          return AuthErrorCode.configuration;
        default:
          _debugLog('An unexpected auth related exception caught.');
          _debugLog('Code: GoogleSignInExceptionCode.${e.code.toString()}');
          _debugLog('Desc: ${e.description}');
          return AuthErrorCode.unknown;
      }
    } else if (e is SocketException) {
      return AuthErrorCode.network;
    }

    _debugLog('Unexpected exception caught: ${e.toString()}');

    return AuthErrorCode.unknown;
  }

  void _onAuthenticationEvent(GoogleSignInAuthenticationEvent event) {
    switch (event) {
      case GoogleSignInAuthenticationEventSignIn(:final user):
        _user = user;

      case GoogleSignInAuthenticationEventSignOut():
        _user = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  void _onAuthenticationError(Object error) {
    _isLoading = false;
    _errorCode = _translateException(error);
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    try {
      await GoogleSignInService.attemptLightweightAuthentication();
    } catch (e) {
      _errorCode = _translateException(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Attempts to login the user.
  ///
  /// In case of success, it returns without any error code.
  ///
  /// Following are the possible error codes:
  /// - `AuthErrorCode.cancelled`: When user explicitly cancels the sign-in process.
  /// - `AuthErrorCode.interupted`: When some thing interupts the sign-in process, but its not
  ///                             the user itself.
  /// - `AuthErrorCode.configuration`: When there is some client configuration problem.
  /// - `AuthErrorCode.network`: When internet is bad.
  /// - `AuthErrorCode.unknown`: When an unexpected error occurs.
  Future<AuthErrorCode?> signIn() async {
    if (_isLoading) return null;

    _isLoading = true;
    _errorCode = null;
    notifyListeners();

    try {
      await GoogleSignInService.signIn();
    } catch (e) {
      _errorCode = _translateException(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return _errorCode;
  }

  /// Attempts to sign out the logged-in user.
  ///
  /// In case no user is logged-in, it returns without any error code.
  ///
  /// Expected error codes are only two:
  /// - `AuthErrorCode.configuration`: When there is some problem related to configuration.
  /// - `AuthErrorCode.unknown`: When an unknown error occurs.
  Future<AuthErrorCode?> signOut() async {
    if (_user == null) {
      return null;
    }

    _errorCode = null;
    _isLoading = true;
    notifyListeners();

    try {
      await GoogleSignInService.signOut();
    } catch (e) {
      _errorCode = _translateException(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return _errorCode;
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}
