import 'package:get_it/get_it.dart';

import 'data/rider_repository.dart';
import 'presentation/rider_cubit.dart';

void registerRider(GetIt sl) {
  sl.registerLazySingleton(() => RiderRepository(sl()));
  // Shared across the rider's tabs (route + load summary read one state).
  sl.registerLazySingleton(() => RiderCubit(sl(), sl(), sl()));
}
