import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_models.dart';

enum SigninStatus {
  authenticated,
  invalidCredentials,
  invalidRequest,
  unavailable,
}

class SigninOutcome {
  const SigninOutcome._({
    required this.status,
    this.session,
    this.httpStatus,
  });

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
      return SigninOutcome.failure(
        switch (status) {
          401 => SigninStatus.invalidCredentials,
          400 => SigninStatus.invalidRequest,
          _ => SigninStatus.unavailable,
        },
        httpStatus: status,
      );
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
    var resolvedRole = fallbackRole;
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
          serverRoleLabel = roleId != null ? '$roleName (ID $roleId)' : roleName;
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
    final refreshExpires = (data['refresh_token_expires_at'] as String?)?.trim();
    return UserSession(
      fullName: (fullName != null && fullName.isNotEmpty)
          ? fullName
          : resolvedRole.demoName,
      email: (email != null && email.isNotEmpty) ? email : fallbackEmail,
      phone: resolvedRole.demoPhone,
      role: resolvedRole,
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
