import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/bloc/session_cubit.dart';
import '../../../../app/di/app_di.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/snack.dart';
import '../bloc/auth_bloc.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AuthBloc>(),
      child: const _LoginBody(),
    );
  }
}

class _LoginBody extends StatefulWidget {
  const _LoginBody();
  @override
  State<_LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<_LoginBody> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();

  // Visual hint only — the backend routes by the number's role either way.
  // Default is the customer flow; tapping the toggle flips to the partner flow.
  bool _partnerMode = false;

  // Login always renders on the light, photo-friendly palette so the farm hero
  // blends regardless of the app's dark-mode preference.
  static const _p = AppPalette.light;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _p.surface,
      body: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, state) {
          if (state.status == AuthStatus.success && state.result != null) {
            context
                .read<SessionCubit>()
                .signIn(state.result!.token, state.result!.user);
          } else if (state.status == AuthStatus.failure && state.error != null) {
            context.toast(state.error!, danger: true);
          }
          if (state.step == AuthStep.phone) _otp.clear();
        },
        builder: (context, state) {
          return LayoutBuilder(
            builder: (context, constraints) {
              // The farm photo is the hero: ~68% of the available height.
              // The form fills the rest and sits right under the photo, so
              // there is no empty gap at the bottom.
              final heroHeight = constraints.maxHeight * 0.58;
              return Column(
                children: [
                  _hero(heroHeight),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 460),
                        padding: const EdgeInsets.fromLTRB(
                            AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Worli Dairy',
                              textAlign: TextAlign.center,
                              style: AppType.display(
                                size: AppFont.display,
                                color: _p.textPrimary,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpace.xs),
                            Text(
                              state.step == AuthStep.phone
                                  ? (_partnerMode
                                      ? 'Delivery partner · use your registered number'
                                      : 'Fresh milk, delivered every morning')
                                  : 'Enter the 6-digit code',
                              textAlign: TextAlign.center,
                              style: AppType.ui(
                                size: AppFont.body,
                                color: _p.textSecondary,
                                weight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: AppSpace.lg),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              child: state.step == AuthStep.phone
                                  ? _phoneStep(context, state)
                                  : _otpStep(context, state),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _hero(double height) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/login_hero.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          // Fade the bottom of the photo into the form surface seamlessly.
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 110,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_p.surface.withValues(alpha: 0), _p.surface],
                  stops: const [0, 0.92],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration({required String hint, Widget? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      filled: true,
      fillColor: _p.surfaceMuted,
      hintStyle: TextStyle(color: _p.textTertiary),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: _p.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: _p.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: _p.brand, width: 1.6),
      ),
    );
  }

  Widget _phoneStep(BuildContext context, AuthState state) {
    return Column(
      key: const ValueKey('phone'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          // No autofill / suggestions — the field is always empty to start.
          autofillHints: const [],
          enableSuggestions: false,
          autocorrect: false,
          style: AppType.ui(
              size: AppFont.bodyLg, color: _p.textPrimary, letterSpacing: 1),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: _decoration(
            hint: '98765 43210',
            prefix: Icon(LucideIcons.phone, size: 18, color: _p.brand),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpace.xl),
        PrimaryButton(
          label: 'Send OTP',
          busy: state.busy,
          background: _p.brand,
          foreground: _p.onBrand,
          disabledBackground: _p.surfaceMuted,
          disabledForeground: _p.textTertiary,
          onPressed: _phone.text.length == 10
              ? () => context.read<AuthBloc>().add(AuthOtpRequested(_phone.text))
              : null,
        ),
        const SizedBox(height: AppSpace.lg),
        Row(children: [
          Expanded(child: Divider(color: _p.outline, height: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Text(
              'or',
              style: AppType.ui(
                  size: AppFont.small,
                  color: _p.textTertiary,
                  weight: FontWeight.w400),
            ),
          ),
          Expanded(child: Divider(color: _p.outline, height: 1)),
        ]),
        const SizedBox(height: AppSpace.lg),
        OutlinedButton.icon(
          onPressed: () => setState(() => _partnerMode = !_partnerMode),
          icon: Icon(_partnerMode ? LucideIcons.user : LucideIcons.truck,
              size: 18, color: _p.brand),
          label: Text(
            _partnerMode
                ? 'Sign in as a customer'
                : 'Sign in as a delivery partner',
            style: AppType.ui(
                size: AppFont.body, color: _p.brand, weight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            side: BorderSide(color: _p.brand.withValues(alpha: 0.4)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
        ),
      ],
    );
  }

  Widget _otpStep(BuildContext context, AuthState state) {
    return Column(
      key: const ValueKey('otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          autofocus: true,
          textAlign: TextAlign.center,
          autofillHints: const [],
          enableSuggestions: false,
          autocorrect: false,
          style: AppType.ui(
            size: 26,
            color: _p.textPrimary,
            weight: FontWeight.w600,
            letterSpacing: 10,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: _decoration(hint: '••••••'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'Demo build · use code ${state.devOtp ?? '123456'}',
          textAlign: TextAlign.center,
          style: AppType.ui(
              size: AppFont.small,
              color: _p.textTertiary,
              weight: FontWeight.w400),
        ),
        const SizedBox(height: AppSpace.xl),
        PrimaryButton(
          label: 'Verify & continue',
          busy: state.busy,
          background: _p.brand,
          foreground: _p.onBrand,
          disabledBackground: _p.surfaceMuted,
          disabledForeground: _p.textTertiary,
          onPressed: _otp.text.length == 6
              ? () => context.read<AuthBloc>().add(
                    AuthOtpSubmitted(phone: state.phone, otp: _otp.text),
                  )
              : null,
        ),
        const SizedBox(height: AppSpace.sm),
        TextButton(
          onPressed: () => context.read<AuthBloc>().add(const AuthBackToPhone()),
          child: Text(
            'Use a different number',
            style: AppType.ui(
                size: AppFont.body, color: _p.brand, weight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
