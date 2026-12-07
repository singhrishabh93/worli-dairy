/// The signed-in user, matching `toPublicUser` in apps/api auth.service.ts.
enum UserRole { consumer, rider, admin, unknown }

UserRole roleFromString(String? raw) {
  switch (raw) {
    case 'CONSUMER':
      return UserRole.consumer;
    case 'RIDER':
      return UserRole.rider;
    case 'ADMIN':
      return UserRole.admin;
    default:
      return UserRole.unknown;
  }
}

String roleToString(UserRole role) {
  switch (role) {
    case UserRole.consumer:
      return 'CONSUMER';
    case UserRole.rider:
      return 'RIDER';
    case UserRole.admin:
      return 'ADMIN';
    case UserRole.unknown:
      return 'UNKNOWN';
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    this.customerId,
    this.riderId,
    this.walletBalancePaise,
    this.referralCode,
  });

  final String id;
  final String phone;
  final String name;
  final UserRole role;
  final String? customerId;
  final String? riderId;
  final int? walletBalancePaise;
  final String? referralCode;

  bool get isConsumer => role == UserRole.consumer;
  bool get isRider => role == UserRole.rider;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as String,
        phone: json['phone'] as String? ?? '',
        name: json['name'] as String? ?? '',
        role: roleFromString(json['role'] as String?),
        customerId: json['customerId'] as String?,
        riderId: json['riderId'] as String?,
        walletBalancePaise: json['walletBalancePaise'] as int?,
        referralCode: json['referralCode'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'name': name,
        'role': roleToString(role),
        'customerId': customerId,
        'riderId': riderId,
        'walletBalancePaise': walletBalancePaise,
        'referralCode': referralCode,
      };
}
