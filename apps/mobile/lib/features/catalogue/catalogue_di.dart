import 'package:get_it/get_it.dart';

import 'data/catalogue_repository.dart';

void registerCatalogue(GetIt sl) {
  sl.registerLazySingleton(() => CatalogueRepository(sl()));
}
