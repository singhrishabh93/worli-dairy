import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_type.dart';

enum ToastKind { success, error, warning, info }

/// `context.toast('Saved')` — one-line feedback.
/// Floating, rounded, and coloured by meaning (your palette, not grey):
/// green for done, red for errors, amber for warnings, ink for neutral info.
extension Snack on BuildContext {
  void toast(String message, {bool danger = false, ToastKind? kind}) {
    _showToast(this, message, kind ?? (danger ? ToastKind.error : ToastKind.info));
  }

  void toastSuccess(String message) => _showToast(this, message, ToastKind.success);
  void toastError(String message) => _showToast(this, message, ToastKind.error);
  void toastWarning(String message) => _showToast(this, message, ToastKind.warning);
}

void _showToast(BuildContext context, String message, ToastKind kind) {
  final p = context.palette;

  final (Color bg, Color fg, IconData icon) = switch (kind) {
    ToastKind.success => (p.success, Colors.white, LucideIcons.checkCircle2),
    ToastKind.error => (p.danger, Colors.white, LucideIcons.alertCircle),
    ToastKind.warning => (p.warning, Colors.white, LucideIcons.alertTriangle),
    ToastKind.info => (p.textPrimary, Colors.white, LucideIcons.info),
  };

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
        elevation: 6,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(AppSpace.lg),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg, vertical: AppSpace.md),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        content: Row(
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                message,
                style: AppType.ui(
                    size: AppFont.body, color: fg, weight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
}
