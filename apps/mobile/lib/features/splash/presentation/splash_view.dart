import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';

/// Branded splash: the Worli Dairy crest on the app background. Shown on cold
/// start while the session loads.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/worli-logo.png',
              height: 128,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              'Worli Dairy',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: AppFont.h2,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              'Fresh, every morning',
              style: TextStyle(color: p.textSecondary, fontSize: AppFont.body),
            ),
            const SizedBox(height: AppSpace.section),
            SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: p.brand),
            ),
          ],
        ),
      ),
    );
  }
}
