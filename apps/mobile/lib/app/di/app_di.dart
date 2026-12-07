import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../core/config/app_config.dart';
import '../../core/network/clients/dio_client.dart';
import '../../core/services/connectivity_service.dart';
import '../../core/services/session_manager.dart';
import '../../core/storage/local_store.dart';
import '../../features/rider/data/offline_queue.dart';
import '../bloc/theme_cubit.dart';

// Feature registrations (defined in each feature's di.dart).
import '../../features/auth/auth_di.dart';
import '../../features/catalogue/catalogue_di.dart';
import '../../features/subscriptions/subscriptions_di.dart';
import '../../features/wallet/wallet_di.dart';
import '../../features/offers/offers_di.dart';
import '../../features/rider/rider_di.dart';

final GetIt sl = GetIt.instance;

/// Called once at startup, after SessionManager + LocalStore are opened.
Future<void> initDependencies({
  required SessionManager session,
  required LocalStore store,
  required OfflineQueue riderQueue,
}) async {
  // --- Core singletons ---
  sl.registerSingleton<AppConfig>(AppConfig.instance);
  sl.registerSingleton<SessionManager>(session);
  sl.registerSingleton<LocalStore>(store);
  sl.registerSingleton<OfflineQueue>(riderQueue);
  sl.registerLazySingleton<Dio>(() => DioClient.create(sl(), sl()));
  sl.registerLazySingleton<ConnectivityService>(() => ConnectivityService());
  sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit(sl()));

  // --- Features ---
  registerAuth(sl);
  registerCatalogue(sl);
  registerSubscriptions(sl);
  registerWallet(sl);
  registerOffers(sl);
  registerRider(sl);
}
