import 'package:flutter/material.dart';

import '../theme.dart';

/// Khóa của ScaffoldMessenger toàn app, để hiện thông báo ở bất kỳ đâu.
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

void showNotice(
  String message, {
  Duration duration = const Duration(milliseconds: 2500),
}) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.dark,
        duration: duration,
      ),
    );
}
