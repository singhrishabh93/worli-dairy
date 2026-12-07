/// Runtime configuration, selected by a compile-time flavor.
///
/// Default is `production`, which points at the live Render API, so a plain
/// `flutter run` works on-device with no extra flags. Override with:
///   flutter run --dart-define=FLAVOR=development
enum AppFlavor { development, production }

class AppConfig {
  AppConfig._({
    required this.flavor,
    required this.apiBaseUrl,
    required this.appName,
  });

  final AppFlavor flavor;
  final String apiBaseUrl;
  final String appName;

  static late AppConfig _instance;
  static AppConfig get instance => _instance;

  static void initializeFromFlavor(String raw) {
    switch (raw.toLowerCase()) {
      case 'development':
        _instance = AppConfig._(
          flavor: AppFlavor.development,
          apiBaseUrl: 'http://10.0.2.2:8080', // Android emulator → host localhost
          appName: 'Worli Dairy Dev',
        );
        break;
      case 'production':
      default:
        _instance = AppConfig._(
          flavor: AppFlavor.production,
          apiBaseUrl: 'https://worli-api.onrender.com',
          appName: 'Worli Dairy',
        );
    }
  }

  bool get isProduction => flavor == AppFlavor.production;
}
