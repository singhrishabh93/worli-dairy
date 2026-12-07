import 'package:get_it/get_it.dart';

import 'data/offers_repository.dart';
import 'presentation/offers_cubit.dart';

void registerOffers(GetIt sl) {
  sl.registerLazySingleton(() => OffersRepository(sl()));
  sl.registerFactory(() => OffersCubit(sl()));
}
