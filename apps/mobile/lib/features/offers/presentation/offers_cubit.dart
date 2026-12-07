import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/offer_models.dart';
import '../data/offers_repository.dart';

enum OffersStatus { loading, ready, error }

class OffersState extends Equatable {
  const OffersState({
    this.status = OffersStatus.loading,
    this.offers = const [],
    this.streak,
    this.error,
  });

  final OffersStatus status;
  final List<ConsumerOffer> offers;
  final StreakSummary? streak;
  final String? error;

  OffersState copyWith({
    OffersStatus? status,
    List<ConsumerOffer>? offers,
    StreakSummary? streak,
    String? error,
  }) =>
      OffersState(
        status: status ?? this.status,
        offers: offers ?? this.offers,
        streak: streak ?? this.streak,
        error: error,
      );

  @override
  List<Object?> get props => [status, offers, streak, error];
}

class OffersCubit extends Cubit<OffersState> {
  OffersCubit(this._repo) : super(const OffersState());

  final OffersRepository _repo;

  Future<void> load() async {
    emit(state.copyWith(status: OffersStatus.loading, error: null));
    try {
      final results = await Future.wait([_repo.getOffers(), _repo.getStreak()]);
      emit(state.copyWith(
        status: OffersStatus.ready,
        offers: results[0] as List<ConsumerOffer>,
        streak: results[1] as StreakSummary,
      ));
    } catch (e) {
      emit(state.copyWith(status: OffersStatus.error, error: e.toString()));
    }
  }

  /// Claim a trial; returns its title (throws Failure on error).
  Future<String> claimTrial(String offerId) async {
    final title = await _repo.claimTrial(offerId: offerId);
    await load();
    return title;
  }
}
