import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/subscription_models.dart';
import '../data/subscriptions_repository.dart';

enum SubStatus { loading, ready, error }

class SubscriptionsState extends Equatable {
  const SubscriptionsState({
    this.status = SubStatus.loading,
    this.items = const [],
    this.error,
  });

  final SubStatus status;
  final List<Subscription> items;
  final String? error;

  SubscriptionsState copyWith({
    SubStatus? status,
    List<Subscription>? items,
    String? error,
  }) =>
      SubscriptionsState(
        status: status ?? this.status,
        items: items ?? this.items,
        error: error,
      );

  @override
  List<Object?> get props => [status, items, error];
}

/// Owns the consumer's subscription list. Mutating actions return the server's
/// change-effect message (when applicable) so the UI can explain the 8 PM
/// cutoff, then refresh the list silently.
class SubscriptionsCubit extends Cubit<SubscriptionsState> {
  SubscriptionsCubit(this._repo) : super(const SubscriptionsState());

  final SubscriptionsRepository _repo;

  Future<void> load() async {
    emit(state.copyWith(status: SubStatus.loading, error: null));
    try {
      final items = await _repo.list();
      emit(state.copyWith(status: SubStatus.ready, items: items));
    } catch (e) {
      emit(state.copyWith(status: SubStatus.error, error: e.toString()));
    }
  }

  Future<void> _refreshSilently() async {
    try {
      final items = await _repo.list();
      emit(state.copyWith(status: SubStatus.ready, items: items));
    } catch (_) {/* keep current list */}
  }

  Future<String> changeQuantity(String id, int quantity) async {
    final r = await _repo.changeQuantity(id, quantity);
    await _refreshSilently();
    return r.effect.message;
  }

  Future<String> setStatus(String id, String status) async {
    final r = await _repo.setStatus(id, status);
    await _refreshSilently();
    return r.effect.message;
  }

  Future<void> skip(String id, String date) => _repo.skip(id, date);
  Future<void> unskip(String id, String date) => _repo.unskip(id, date);

  /// One-time add-on for a specific editable date.
  Future<void> addAddon({
    required String productId,
    required int quantity,
    required String date,
  }) async {
    await _repo.addAddon(
      productId: productId,
      quantity: quantity,
      date: date,
    );
    await _refreshSilently();
  }

  Future<String> create({
    required String productId,
    required int quantity,
    required String frequency,
    List<int>? weekdays,
  }) async {
    final r = await _repo.create(
      productId: productId,
      quantity: quantity,
      frequency: frequency,
      weekdays: weekdays,
    );
    await _refreshSilently();
    return r.effect.message;
  }
}
