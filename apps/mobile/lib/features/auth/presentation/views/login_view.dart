import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/bloc/session_cubit.dart';
import '../../../../app/di/app_di.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/labeled_field.dart';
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

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (a, b) => a.status != b.status,
          listener: (context, state) {
            if (state.status == AuthStatus.success && state.result != null) {
              context
                  .read<SessionCubit>()
                  .signIn(state.result!.token, state.result!.user);
            } else if (state.status == AuthStatus.failure && state.error != null) {
              context.toast(state.error!, danger: true);
            }
            // Keep the OTP box clean when moving back to phone.
            if (state.step == AuthStep.phone) _otp.clear();
          },
          builder: (context, state) {
            return SingleChildScrollView(
              child: ContentContainer(
                maxWidth: 420,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.xl, vertical: AppSpace.section),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpace.xl),
                    Image.asset('assets/images/worli-logo.png', height: 96),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      'Worli Dairy',
                      style: TextStyle(
                        fontSize: AppFont.h1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      state.step == AuthStep.phone
                          ? 'Sign in to your account'
                          : 'Enter the 6-digit code',
                      style: TextStyle(color: p.textSecondary, fontSize: AppFont.body),
                    ),
                    const SizedBox(height: AppSpace.section),
                    state.step == AuthStep.phone
                        ? _phoneStep(context, state)
                        : _otpStep(context, state),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _phoneStep(BuildContext context, AuthState state) {
    return Column(
      key: const ValueKey('phone'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: 'Mobile number',
          child: TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofocus: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: const InputDecoration(
              hintText: '9999999999',
              prefixIcon: Icon(LucideIcons.phone, size: 18),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        PrimaryButton(
          label: 'Send OTP',
          busy: state.busy,
          onPressed: _phone.text.length == 10
              ? () => context.read<AuthBloc>().add(AuthOtpRequested(_phone.text))
              : null,
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          'We’ll text you a one-time code. New numbers create a customer account.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.palette.textTertiary,
            fontSize: AppFont.small,
          ),
        ),
      ],
    );
  }

  Widget _otpStep(BuildContext context, AuthState state) {
    final p = context.palette;
    return Column(
      key: const ValueKey('otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: 'OTP',
          child: TextField(
            controller: _otp,
            keyboardType: TextInputType.number,
            autofocus: true,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: 8,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: const InputDecoration(hintText: '••••••'),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          // This is a mock-OTP take-home build; the code is fixed.
          'Demo build · OTP is ${state.devOtp ?? '123456'}',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.textTertiary, fontSize: AppFont.small),
        ),
        const SizedBox(height: AppSpace.xl),
        PrimaryButton(
          label: 'Verify & continue',
          busy: state.busy,
          onPressed: _otp.text.length == 6
              ? () => context.read<AuthBloc>().add(
                    AuthOtpSubmitted(phone: state.phone, otp: _otp.text),
                  )
              : null,
        ),
        const SizedBox(height: AppSpace.sm),
        TextButton(
          onPressed: () => context.read<AuthBloc>().add(const AuthBackToPhone()),
          child: const Text('Use a different number'),
        ),
      ],
    );
  }
}
