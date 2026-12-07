import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pill CTA with a built-in busy state. Disables + shows a spinner while [busy].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.background,
    this.foreground,
    this.disabledBackground,
    this.disabledForeground,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;

  /// Optional colour overrides. When any is set, the button renders a visible
  /// disabled state (grey pill) instead of the near-transparent Material
  /// default — useful on photo backgrounds like the login screen.
  final Color? background;
  final Color? foreground;
  final Color? disabledBackground;
  final Color? disabledForeground;

  @override
  Widget build(BuildContext context) {
    final hasOverride = background != null ||
        foreground != null ||
        disabledBackground != null ||
        disabledForeground != null;
    return ElevatedButton(
      onPressed: busy ? null : onPressed,
      style: hasOverride
          ? ElevatedButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              disabledBackgroundColor: disabledBackground,
              disabledForegroundColor: disabledForeground,
            )
          : null,
      child: busy
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}

/// Secondary (outlined) pill button.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.palette.danger : context.palette.brand;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
