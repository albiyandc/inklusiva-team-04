import '../customer/customer_models.dart';

enum UserRole {
  pelanggan(
    label: 'Pelanggan',
    demoName: 'Pelanggan contoh',
    demoEmail: 'pelanggan@contoh.id',
    demoPhone: '08xx-xxxx-1234',
    heroTitle: 'Perawatan yang\nlebih dekat.',
    heroSubtitle: 'Layanan pijat dengan pendampingan unit organisasi.',
  ),
  terapis(
    label: 'Terapis',
    demoName: 'Terapis A',
    demoEmail: 'terapis@contoh.id',
    demoPhone: '08xx-xxxx-5678',
    heroTitle: 'Siap melayani,\ndengan pendampingan.',
    heroSubtitle: 'Layanan pijat dengan pendampingan unit organisasi.',
  ),
  pengelola(
    label: 'Pengelola',
    demoName: 'Unit Pengelola',
    demoEmail: 'pengelola@contoh.id',
    demoPhone: '08xx-xxxx-9012',
    heroTitle: 'Kelola layanan\ndengan teratur.',
    heroSubtitle: 'Layanan pijat dengan pendampingan unit organisasi.',
  );

  const UserRole({
    required this.label,
    required this.demoName,
    required this.demoEmail,
    required this.demoPhone,
    required this.heroTitle,
    required this.heroSubtitle,
  });

  final String label;
  final String demoName;
  final String demoEmail;
  final String demoPhone;
  final String heroTitle;
  final String heroSubtitle;
}

class ApiAuthProof {
  const ApiAuthProof({
    required this.endpoint,
    required this.statusCode,
    required this.serverRole,
    required this.hasAccessToken,
    required this.hasRefreshToken,
  });

  final String endpoint;
  final int statusCode;
  final String serverRole;
  final bool hasAccessToken;
  final bool hasRefreshToken;
}

class UserSession {
  const UserSession({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    this.userId,
    this.accessToken,
    this.refreshToken,
    this.accessTokenExpiresAt,
    this.refreshTokenExpiresAt,
    this.roleIds = const [],
    this.customerProfile,
    this.apiProof,
    this.isDemo = false,
  });

  factory UserSession.demo(UserRole role) => UserSession(
    fullName: role.demoName,
    email: role.demoEmail,
    phone: role.demoPhone,
    role: role,
    isDemo: true,
  );

  final String fullName;
  final String email;
  final String phone;
  final UserRole role;
  final int? userId;
  final String? accessToken;
  final String? refreshToken;
  final String? accessTokenExpiresAt;
  final String? refreshTokenExpiresAt;
  final List<int> roleIds;
  final CustomerProfile? customerProfile;
  final ApiAuthProof? apiProof;
  final bool isDemo;

  bool get hasCustomerRole =>
      roleIds.contains(20) || role == UserRole.pelanggan;

  UserSession copyWith({
    String? fullName,
    String? email,
    String? phone,
    UserRole? role,
    int? userId,
    String? accessToken,
    String? refreshToken,
    String? accessTokenExpiresAt,
    String? refreshTokenExpiresAt,
    List<int>? roleIds,
    CustomerProfile? customerProfile,
    ApiAuthProof? apiProof,
    bool? isDemo,
  }) {
    return UserSession(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      userId: userId ?? this.userId,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      accessTokenExpiresAt: accessTokenExpiresAt ?? this.accessTokenExpiresAt,
      refreshTokenExpiresAt:
          refreshTokenExpiresAt ?? this.refreshTokenExpiresAt,
      roleIds: roleIds ?? this.roleIds,
      customerProfile: customerProfile ?? this.customerProfile,
      apiProof: apiProof ?? this.apiProof,
      isDemo: isDemo ?? this.isDemo,
    );
  }

  String get contextBadge =>
      isDemo ? '${role.label} / Data contoh' : '${role.label} / $fullName';
}
