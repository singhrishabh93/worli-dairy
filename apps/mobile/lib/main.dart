import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'app/di/app_di.dart';
import 'core/config/app_config.dart';
import 'core/services/session_manager.dart';
import 'core/storage/local_store.dart';
import 'features/rider/data/offline_queue.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Flavor → API base URL. Defaults to production (live Render API), so a plain
  // `flutter run` works on-device. Override: --dart-define=FLAVOR=development
  const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'production');
  AppConfig.initializeFromFlavor(flavor);

  await Hive.initFlutter();

  final store = await LocalStore.open();
  final riderQueue = await OfflineQueue.open();
  final session = SessionManager();
  await session.load();

  await initDependencies(
    session: session,
    store: store,
    riderQueue: riderQueue,
  );

  runApp(const App());
}
