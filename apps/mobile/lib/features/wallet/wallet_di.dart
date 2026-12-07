import 'package:get_it/get_it.dart';

import 'data/wallet_repository.dart';
import 'presentation/wallet_cubit.dart';

void registerWallet(GetIt sl) {
  sl.registerLazySingleton(() => WalletRepository(sl()));
  // Shared so Home + Wallet tab reflect the same balance.
  sl.registerLazySingleton(() => WalletCubit(sl()));
}
