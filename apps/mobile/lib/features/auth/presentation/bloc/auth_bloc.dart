import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/models/auth_user.dart';
import '../../data/auth_repository.dart';

// ----- Events -----
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthOtpRequested extends AuthEvent {
  const AuthOtpRequested(this.phone);
  final String phone;
  @override
  List<Object?> get props => [phone];
}

class AuthOtpSubmitted extends AuthEvent {
  const AuthOtpSubmitted({required this.phone, required this.otp, this.name});
  final String phone;
  final String otp;
  final String? name;
  @override
  List<Object?> get props => [phone, otp, name];
}

class AuthBackToPhone extends AuthEvent {
  const AuthBackToPhone();
}

// ----- State -----
enum AuthStep { phone, otp }

enum AuthStatus { idle, loading, success, failure }

class AuthState extends Equatable {
  const AuthState({
    this.step = AuthStep.phone,
    this.status = AuthStatus.idle,
    this.phone = '',
    this.devOtp,
    this.error,
    this.result,
  });

  final AuthStep step;
  final AuthStatus status;
  final String phone;
  final String? devOtp;
  final String? error;
  final VerifyResult? result;

  bool get busy => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStep? step,
    AuthStatus? status,
    String? phone,
    String? devOtp,
    String? error,
    VerifyResult? result,
    bool clearError = false,
  }) {
    return AuthState(
      step: step ?? this.step,
      status: status ?? this.status,
      phone: phone ?? this.phone,
      devOtp: devOtp ?? this.devOtp,
      error: clearError ? null : (error ?? this.error),
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [step, status, phone, devOtp, error, result];
}

// ----- Bloc -----
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repo) : super(const AuthState()) {
    on<AuthOtpRequested>(_onRequested);
    on<AuthOtpSubmitted>(_onSubmitted);
    on<AuthBackToPhone>((_, emit) =>
        emit(state.copyWith(step: AuthStep.phone, status: AuthStatus.idle, clearError: true)));
  }

  final AuthRepository _repo;

  Future<void> _onRequested(AuthOtpRequested e, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading, phone: e.phone, clearError: true));
    try {
      final r = await _repo.requestOtp(e.phone);
      emit(state.copyWith(
        step: AuthStep.otp,
        status: AuthStatus.idle,
        devOtp: r.devOtp,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(status: AuthStatus.failure, error: f.message));
    }
  }

  Future<void> _onSubmitted(AuthOtpSubmitted e, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final r = await _repo.verifyOtp(phone: e.phone, otp: e.otp, name: e.name);
      if (r.user.role == UserRole.admin) {
        emit(state.copyWith(
          status: AuthStatus.failure,
          error: 'Admin accounts sign in on the web panel, not the app.',
        ));
        return;
      }
      emit(state.copyWith(status: AuthStatus.success, result: r));
    } on Failure catch (f) {
      emit(state.copyWith(status: AuthStatus.failure, error: f.message));
    }
  }
}
