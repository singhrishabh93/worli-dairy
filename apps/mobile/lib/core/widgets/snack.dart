import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// `context.toast('Saved')` — one-line feedback. Danger variant for errors.
extension Snack on BuildContext {
  void toast(String message, {bool danger = false}) {
    final p = palette;
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: danger ? p.danger : p.textPrimary,
        ),
      );
  }
}
