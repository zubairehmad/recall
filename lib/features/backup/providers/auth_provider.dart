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
  GoogleSignInAccount? _user;
  bool _isLoading = true;

  bool get isLoggedIn => _user != null;
  GoogleSignInAccount? get user => _user;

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

  AuthProviderException _translateException(Object e) {
    if (e is GoogleSignInException) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
          final desc = e.description?.toLowerCase() ?? '';

          if (desc.contains('account reauth failed')) {
            // This one happens to come when i try to select an account with my wifi/internet
            // turned off. So I am returning network error in this case.
            return AuthProviderException(
              code: AuthErrorCode.network,
              message:
                  "Likely an internet connectivity issue. Please check your internet connection.",
            );
          }

          return AuthProviderException(
            code: AuthErrorCode.cancelled,
            message: 'Sign-in cancelled.',
          );
        case GoogleSignInExceptionCode.interrupted:
          return AuthProviderException(
            code: AuthErrorCode.interrupted,
            message: 'Sign-in process interrupted.',
          );
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          _debugLog(
            'A GoogleSignInException related to misconfiguration caught, description: ${e.description}',
          );
          return AuthProviderException(
            code: AuthErrorCode.configuration,
            message:
                'A google sign-in related configuration error occured. Description: ${e.description}',
          );
        default:
          _debugLog('An unexpected auth related exception caught.');
          _debugLog('Code: GoogleSignInExceptionCode.${e.code.toString()}');
          _debugLog('Desc: ${e.description}');
          return AuthProviderException(
            code: AuthErrorCode.unknown,
            message:
                'An unexpected error occured related to google sign in. Error: ${e.code.toString()} - ${e.description}',
          );
      }
    } else if (e is SocketException) {
      return AuthProviderException(
        code: AuthErrorCode.network,
        message: 'Operation failed. Please check your internet connection.',
      );
    }

    _debugLog('Unexpected exception caught: ${e.toString()}');

    return AuthProviderException(
      code: AuthErrorCode.unknown,
      message: 'An unexpected error occured. Please retry after a while.',
    );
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
    _debugLog('Error originated in authentication stream: ${error.toString()}');
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    try {
      await GoogleSignInService.attemptLightweightAuthentication();
    } catch (e) {
      _debugLog('Restoring session failed: ${e.toString()}');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Attempts to login the user.
  ///
  /// If a sign-in is already in progress, it returns without throwing any exception.
  ///
  /// In case of error, it can throw [AuthProviderException] with following error codes:
  /// - `AuthErrorCode.cancelled`: When user explicitly cancels the sign-in process.
  /// - `AuthErrorCode.interupted`: When some thing interupts the sign-in process, but its not
  ///                             the user itself.
  /// - `AuthErrorCode.configuration`: When there is some client configuration problem.
  /// - `AuthErrorCode.network`: When internet is bad.
  /// - `AuthErrorCode.unknown`: When an unexpected error occurs.
  Future<void> signIn() async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      await GoogleSignInService.signIn();
    } catch (e) {
      throw _translateException(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Attempts to sign out the logged-in user.
  ///
  /// In case no user is logged-in, it returns without throwing any exception.
  ///
  /// In case of error, it can throw [AuthProviderException] with following error codes:
  /// - `AuthErrorCode.configuration`: When there is some problem related to configuration.
  /// - `AuthErrorCode.unknown`: When an unknown error occurs.
  Future<void> signOut() async {
    if (_isLoading || _user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      await GoogleSignInService.signOut();
    } catch (e) {
      throw _translateException(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}

class AuthProviderException implements Exception {
  final AuthErrorCode code;
  final String message;

  const AuthProviderException({required this.code, required this.message});

  @override
  String toString() =>
      "AuthProviderException: ${code.toString()}${message.isEmpty ? '' : ' - $message'}";
}
