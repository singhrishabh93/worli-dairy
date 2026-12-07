// Role parsing drives which app shell the user lands on (consumer vs rider),
// so it is worth a guard. These are pure, DI-free checks against the shape the
// API's `toPublicUser` returns.
import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/models/auth_user.dart';

void main() {
  group('roleFromString', () {
    test('maps known server roles', () {
      expect(roleFromString('CONSUMER'), UserRole.consumer);
      expect(roleFromString('RIDER'), UserRole.rider);
      expect(roleFromString('ADMIN'), UserRole.admin);
    });

    test('falls back to unknown for null or unexpected values', () {
      expect(roleFromString(null), UserRole.unknown);
      expect(roleFromString('superuser'), UserRole.unknown);
    });
  });

  group('AuthUser.fromJson', () {
    test('parses a rider and reports isRider', () {
      final u = AuthUser.fromJson({
        'id': 'u1',
        'phone': '7000000001',
        'name': 'Ravi',
        'role': 'RIDER',
        'riderId': 'r1',
      });
      expect(u.isRider, isTrue);
      expect(u.isConsumer, isFalse);
      expect(u.riderId, 'r1');
    });

    test('parses a consumer with wallet + referral and survives a round-trip', () {
      final json = {
        'id': 'u2',
        'phone': '9000000001',
        'name': 'Aarti',
        'role': 'CONSUMER',
        'customerId': 'c1',
        'walletBalancePaise': 12500,
        'referralCode': 'WORLI50',
      };
      final u = AuthUser.fromJson(json);
      expect(u.isConsumer, isTrue);
      expect(u.walletBalancePaise, 12500);
      expect(u.referralCode, 'WORLI50');
      // toJson should mirror fromJson for the fields we round-trip.
      expect(AuthUser.fromJson(u.toJson()).role, UserRole.consumer);
    });

    test('tolerates missing optional fields', () {
      final u = AuthUser.fromJson({'id': 'u3', 'role': 'CONSUMER'});
      expect(u.phone, '');
      expect(u.name, '');
      expect(u.walletBalancePaise, isNull);
    });
  });
}
