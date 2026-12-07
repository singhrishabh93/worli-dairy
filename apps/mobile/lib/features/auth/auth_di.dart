import 'package:get_it/get_it.dart';

import 'data/auth_remote_datasource.dart';
import 'data/auth_repository.dart';
import 'presentation/bloc/auth_bloc.dart';

void registerAuth(GetIt sl) {
  sl.registerLazySingleton(() => AuthRemoteDatasource(sl()));
  sl.registerLazySingleton(() => AuthRepository(sl()));
  sl.registerFactory(() => AuthBloc(sl()));
}
