import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum SignupResult {
  created,
  invalidRequest,
  conflict,
  unavailable,
  uncertain,
  roleNotConfigured,
}

class SignupApi {
  SignupApi._(this._endpoint, this._createClient, this._mitraRoleId);

  static SignupApi? fromConfig({
    required String baseUrl,
    http.Client Function() createClient = http.Client.new,
    int mitraRoleId = const int.fromEnvironment('MITRA_ROLE_ID'),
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
    return SignupApi._(
      uri.replace(path: '$basePath/api/v1/auth/signup'),
      createClient,
      mitraRoleId,
    );
  }

  final Uri _endpoint;
  final http.Client Function() _createClient;
  final int _mitraRoleId;

  Future<SignupResult> createAccount({
    required String fullName,
    required String email,
    required String password,
  }) {
    if (_mitraRoleId <= 0 || _mitraRoleId == 20) {
      return Future.value(SignupResult.roleNotConfigured);
    }
    return _createAccount(fullName, email, password, _mitraRoleId);
  }

  Future<SignupResult> createCustomerAccount({
    required String fullName,
    required String email,
    required String password,
  }) => _createAccount(fullName, email, password, 20);

  Future<SignupResult> _createAccount(
    String fullName,
    String email,
    String password,
    int roleId,
  ) async {
    final request = http.Request('POST', _endpoint)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
      })
      ..body = jsonEncode({
        'email': email,
        'full_name': fullName,
        'master_password': password,
        'id_user_role': roleId,
      });

    final client = _createClient();
    try {
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final status = response.statusCode;
      return switch (status) {
        201 => SignupResult.created,
        400 => SignupResult.invalidRequest,
        409 => SignupResult.conflict,
        >= 500 => SignupResult.uncertain,
        _ => SignupResult.unavailable,
      };
    } on TimeoutException {
      return SignupResult.uncertain;
    } on http.ClientException {
      return SignupResult.uncertain;
    } finally {
      client.close();
    }
  }
}
