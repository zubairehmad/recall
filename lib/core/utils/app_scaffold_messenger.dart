import 'package:flutter/material.dart';

class AppScaffoldMessenger {
  const AppScaffoldMessenger._();

  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  static void showMessage(String msg) {
    final state = messengerKey.currentState;

    if (state != null) {
      state.hideCurrentSnackBar();
      state.showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }
  }
}
