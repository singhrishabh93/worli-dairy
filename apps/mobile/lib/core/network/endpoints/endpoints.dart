/// Central list of API paths, mirroring the Fastify route prefixes in
/// apps/api/src/app.ts. Base URL comes from AppConfig.
class Endpoints {
  Endpoints._();

  // Auth
  static const requestOtp = '/auth/request-otp';
  static const verifyOtp = '/auth/verify-otp';
  static const me = '/auth/me';

  // Catalogue
  static const products = '/catalogue/products';

  // Meta
  static const metaTime = '/meta/time';

  // Consumer — subscriptions
  static const subscriptions = '/subscriptions';
  static String subscription(String id) => '/subscriptions/$id';
  static String skip(String id) => '/subscriptions/$id/skip';
  static String unskip(String id) => '/subscriptions/$id/unskip';
  static const vacations = '/subscriptions/vacations';
  static String vacation(String id) => '/subscriptions/vacations/$id';
  static const addons = '/subscriptions/addons';
  static const instruction = '/subscriptions/instruction';
  static const calendar = '/subscriptions/calendar';

  // Consumer — wallet
  static const wallet = '/wallet';
  static const walletTransactions = '/wallet/transactions';
  static const walletStatement = '/wallet/statement';

  // Consumer — payments
  static const rechargeOrder = '/payments/recharge/order';
  static const rechargeVerify = '/payments/recharge/verify';

  // Consumer — offers
  static const offers = '/offers';
  static const claimTrial = '/offers/claim-trial';
  static const streak = '/offers/streak';

  // Rider
  static const route = '/rider/route';
  static const loadSummary = '/rider/load-summary';
  static String deliver(String id) => '/rider/deliveries/$id/deliver';
  static String notDelivered(String id) => '/rider/deliveries/$id/not-delivered';
  static const sync = '/rider/sync';
}
