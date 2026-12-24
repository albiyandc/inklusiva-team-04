import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../mitra/mitra_api.dart';
import 'auth_models.dart';

enum SigninStatus {
  authenticated,
  invalidCredentials,
  invalidRequest,
  unavailable,
}

class SigninOutcome {
  const SigninOutcome._({required this.status, this.session, this.httpStatus});

  const SigninOutcome.success(UserSession session)
    : this._(
        status: SigninStatus.authenticated,
        session: session,
        httpStatus: 200,
      );

  const SigninOutcome.failure(SigninStatus status, {int? httpStatus})
    : this._(status: status, httpStatus: httpStatus);

  final SigninStatus status;
  final UserSession? session;
  final int? httpStatus;
}

class AuthApi {
  AuthApi._(this._signinEndpoint, this._createClient);

  static const _storage = FlutterSecureStorage();
  String get _mitraSessionKey => 'inklusiva.mitra.session:$_signinEndpoint';

  Future<void> rememberMitraSession(UserSession session) => _storage.write(
    key: _mitraSessionKey,
    value: jsonEncode({
      'email': session.email,
      'name': session.fullName,
      'refresh': session.refreshToken,
      'expires': session.refreshTokenExpiresAt,
    }),
  );

  Future<void> forgetMitraSession() => _storage.delete(key: _mitraSessionKey);

  Future<UserSession?> restoreMitraSession() async {
    final saved = await _storage.read(key: _mitraSessionKey);
    if (saved == null) return null;
    final data = jsonDecode(saved) as Map<String, dynamic>;
    final session = UserSession(
      fullName: data['name'] as String,
      email: data['email'] as String,
      phone: '',
      role: UserRole.terapis,
      refreshToken: data['refresh'] as String?,
      refreshTokenExpiresAt: data['expires'] as String?,
    );
    final refreshed = await refreshMitraSession(session, force: true);
    if (refreshed == null) await forgetMitraSession();
    return refreshed;
  }

  Future<UserSession?> refreshMitraSession(
    UserSession session, {
    bool force = false,
  }) async {
    final accessExpiry = DateTime.tryParse(session.accessTokenExpiresAt ?? '');
    final now = DateTime.now();
    if (!force &&
        (session.accessToken?.isNotEmpty ?? false) &&
        (accessExpiry == null || accessExpiry.isAfter(now))) {
      return session;
    }
    final refresh = session.refreshToken;
    final expiry = DateTime.tryParse(session.refreshTokenExpiresAt ?? '');
    if (refresh == null ||
        refresh.isEmpty ||
        (expiry != null && !expiry.isAfter(now))) {
      return null;
    }
    final request =
        http.Request(
            'POST',
            _signinEndpoint.replace(
              path: _signinEndpoint.path.replaceFirst(
                RegExp(r'/signin$'),
                '/refresh',
              ),
            ),
          )
          ..followRedirects = false
          ..headers['Content-Type'] = 'application/json; charset=utf-8'
          ..body = jsonEncode({'refresh_token': refresh});
    final client = _createClient();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401) return null;
      if (response.statusCode != 200) throw const MitraApiException(0);
      final decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final data = (decoded['data'] ?? decoded) as Map<String, dynamic>;
      final access = data['access_token'] as String?;
      if (access == null || access.isEmpty) throw const FormatException();
      return session.copyWith(
        accessToken: access,
        refreshToken: data['refresh_token'] as String?,
        accessTokenExpiresAt: data['access_token_expires_at'] as String?,
        refreshTokenExpiresAt: data['refresh_token_expires_at'] as String?,
      );
    } finally {
      client.close();
    }
  }

  MitraApi get mitraApi => MitraApi(
    _signinEndpoint.replace(
      path: _signinEndpoint.path.replaceFirst(
        RegExp(r'/auth/signin$'),
        '/mitra',
      ),
    ),
    _createClient,
  );

  static AuthApi? fromConfig({
    required String baseUrl,
    http.Client Function() createClient = http.Client.new,
  }) {
    final uri = Uri.tryParse(baseUrl.trim());
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    final local = const ['localhost', '127.0.0.1', '::1'].contains(uri.host);
    if (uri.scheme != 'https' && !(uri.scheme == 'http' && local)) return null;

    final basePath = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return AuthApi._(
      uri.replace(path: '$basePath/api/v1/auth/signin'),
      createClient,
    );
  }

  final Uri _signinEndpoint;
  final http.Client Function() _createClient;

  Uri get endpoint => _signinEndpoint;

  Future<SigninOutcome> signIn({
    required String email,
    required String password,
    required UserRole fallbackRole,
  }) async {
    final request = http.Request('POST', _signinEndpoint)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
      })
      ..body = jsonEncode({'email': email, 'master_password': password});

    final client = _createClient();
    try {
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final bodyText = await streamed.stream.bytesToString();
      final status = streamed.statusCode;
      if (status == 200) {
        final decoded = jsonDecode(bodyText);
        if (decoded is Map<String, dynamic>) {
          return SigninOutcome.success(
            _parseSession(decoded, email, fallbackRole),
          );
        }
        return SigninOutcome.failure(
          SigninStatus.unavailable,
          httpStatus: status,
        );
      }
      return SigninOutcome.failure(switch (status) {
        401 => SigninStatus.invalidCredentials,
        400 => SigninStatus.invalidRequest,
        _ => SigninStatus.unavailable,
      }, httpStatus: status);
    } on TimeoutException {
      return const SigninOutcome.failure(SigninStatus.unavailable);
    } on http.ClientException {
      return const SigninOutcome.failure(SigninStatus.unavailable);
    } on FormatException {
      return const SigninOutcome.failure(SigninStatus.unavailable);
    } finally {
      client.close();
    }
  }

  UserSession _parseSession(
    Map<String, dynamic> data,
    String fallbackEmail,
    UserRole fallbackRole,
  ) {
    final rolesRaw = data['roles'];
    var resolvedRole = fallbackRole == UserRole.terapis
        ? UserRole.pelanggan
        : fallbackRole;
    var serverRoleLabel = fallbackRole.label;
    final roleIds = <int>[];
    if (rolesRaw is List && rolesRaw.isNotEmpty) {
      for (final entry in rolesRaw) {
        if (entry is Map<String, dynamic>) {
          final id = entry['id_user_role'];
          if (id is int) {
            roleIds.add(id);
          } else if (id is num) {
            roleIds.add(id.toInt());
          }
        }
      }
      final first = rolesRaw.first;
      if (first is Map<String, dynamic>) {
        final roleName = (first['user_role'] as String? ?? '').trim();
        final roleLower = roleName.toLowerCase();
        final roleId = first['id_user_role'];
        if (roleName.isNotEmpty) {
          serverRoleLabel = roleId != null
              ? '$roleName (ID $roleId)'
              : roleName;
        } else if (roleId != null) {
          serverRoleLabel = 'Role ID $roleId';
        }
        if (roleLower.contains('terapis') || roleLower.contains('mitra')) {
          resolvedRole = UserRole.terapis;
        } else if (roleLower.contains('pengelola') ||
            roleLower.contains('admin')) {
          resolvedRole = UserRole.pengelola;
        } else if (roleLower.contains('pelanggan') ||
            roleLower.contains('customer')) {
          resolvedRole = UserRole.pelanggan;
        } else if (roleId == 20) {
          resolvedRole = UserRole.pelanggan;
        } else if (roleId == 10) {
          resolvedRole = UserRole.pengelola;
        }
      }
    }

    final fullName = (data['full_name'] as String?)?.trim();
    final email = (data['email'] as String?)?.trim();
    final accessToken = (data['access_token'] as String?)?.trim();
    final refreshToken = (data['refresh_token'] as String?)?.trim();
    final accessExpires = (data['access_token_expires_at'] as String?)?.trim();
    final refreshExpires = (data['refresh_token_expires_at'] as String?)
        ?.trim();
    return UserSession(
      fullName: (fullName != null && fullName.isNotEmpty)
          ? fullName
          : resolvedRole.demoName,
      email: (email != null && email.isNotEmpty) ? email : fallbackEmail,
      phone: resolvedRole.demoPhone,
      role: resolvedRole,
      userId: int.tryParse(data['id_user']?.toString() ?? ''),
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessTokenExpiresAt: accessExpires,
      refreshTokenExpiresAt: refreshExpires,
      roleIds: roleIds,
      apiProof: ApiAuthProof(
        endpoint: _signinEndpoint.path,
        statusCode: 200,
        serverRole: serverRoleLabel,
        hasAccessToken: accessToken != null && accessToken.isNotEmpty,
        hasRefreshToken: refreshToken != null && refreshToken.isNotEmpty,
      ),
    );
  }
}
