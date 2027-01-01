import '../utils/formatters.dart';
import 'outlet_model.dart';

class DashboardTotals {
  final int outlets;
  final int orders;
  final double gross;
  final double youEarn;
  final int awaitingResponse;
  final int inProgress;
  final String currency;

  const DashboardTotals({
    required this.outlets,
    required this.orders,
    required this.gross,
    required this.youEarn,
    required this.awaitingResponse,
    required this.inProgress,
    required this.currency,
  });

  factory DashboardTotals.fromJson(Map<String, dynamic>? j) {
    if (j == null) {
      return const DashboardTotals(
        outlets: 0,
        orders: 0,
        gross: 0,
        youEarn: 0,
        awaitingResponse: 0,
        inProgress: 0,
        currency: '',
      );
    }
    return DashboardTotals(
      outlets: j['outlets'] ?? 0,
      orders: j['orders'] ?? 0,
      gross: parseMoney(j['gross']) ?? 0,
      youEarn: parseMoney(j['you_earn']) ?? 0,
      awaitingResponse: j['awaiting_response'] ?? 0,
      inProgress: j['in_progress'] ?? 0,
      currency: j['currency'] ?? '',
    );
  }
}

class UserModel {
  final String id;
  final String firstName;
  final String lastName;
  final String name;
  final String phone;
  final bool phoneVerified;
  final String? email;
  final bool emailVerified;
  final String role;
  final String status;
  final String? locale;
  final String? createdAt;
  final String? avatarUrl;
  final List<OutletModel> outlets;
  final DashboardTotals totals;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.name,
    required this.phone,
    required this.phoneVerified,
    this.email,
    required this.emailVerified,
    required this.role,
    required this.status,
    this.locale,
    this.createdAt,
    this.avatarUrl,
    this.outlets = const [],
    this.totals = const DashboardTotals(
      outlets: 0,
      orders: 0,
      gross: 0,
      youEarn: 0,
      awaitingResponse: 0,
      inProgress: 0,
      currency: '',
    ),
  });

  bool get isActive => status == 'active';

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'].toString(),
        firstName: j['first_name'] ?? '',
        lastName: j['last_name'] ?? '',
        name: j['name'] ?? '',
        phone: j['phone'] ?? '',
        phoneVerified: j['phone_verified'] == true,
        email: j['email'],
        emailVerified: j['email_verified'] == true,
        role: j['role'] ?? '',
        status: j['status'] ?? '',
        locale: j['locale'],
        createdAt: j['created_at'],
        avatarUrl: j['avatar_url'],
        outlets: (j['outlets'] as List<dynamic>?)
                ?.map((e) => OutletModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        totals: DashboardTotals.fromJson(j['totals'] as Map<String, dynamic>?),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'first_name': firstName,
        'last_name': lastName,
        'name': name,
        'phone': phone,
        'phone_verified': phoneVerified,
        'email': email,
        'email_verified': emailVerified,
        'role': role,
        'status': status,
        'locale': locale,
        'created_at': createdAt,
        'avatar_url': avatarUrl,
      };
}
