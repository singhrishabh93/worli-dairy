import 'package:get_it/get_it.dart';

import 'data/subscriptions_repository.dart';
import 'presentation/calendar_cubit.dart';
import 'presentation/subscriptions_cubit.dart';

void registerSubscriptions(GetIt sl) {
  sl.registerLazySingleton(() => SubscriptionsRepository(sl()));
  // Shared across Home + Subscriptions tab so the list stays in sync.
  sl.registerLazySingleton(() => SubscriptionsCubit(sl()));
  sl.registerFactory(() => CalendarCubit(sl()));
}
