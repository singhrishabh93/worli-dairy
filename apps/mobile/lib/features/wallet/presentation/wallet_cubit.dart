import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/wallet_models.dart';
import '../data/wallet_repository.dart';

enum WalletStatus { loading, ready, error }

class WalletState extends Equatable {
  const WalletState({
    this.status = WalletStatus.loading,
    this.summary,
    this.error,
  });

  final WalletStatus status;
  final WalletSummary? summary;
  final String? error;

  WalletState copyWith({
    WalletStatus? status,
    WalletSummary? summary,
    String? error,
  }) =>
      WalletState(
        status: status ?? this.status,
        summary: summary ?? this.summary,
        error: error,
      );

  @override
  List<Object?> get props => [status, summary, error];
}

class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._repo) : super(const WalletState());

  final WalletRepository _repo;

  Future<void> load() async {
    emit(state.copyWith(status: WalletStatus.loading, error: null));
    try {
      final s = await _repo.getSummary();
      emit(state.copyWith(status: WalletStatus.ready, summary: s));
    } catch (e) {
      emit(state.copyWith(status: WalletStatus.error, error: e.toString()));
    }
  }

  Future<void> refresh() async {
    try {
      final s = await _repo.getSummary();
      emit(state.copyWith(status: WalletStatus.ready, summary: s));
    } catch (_) {}
  }
}
