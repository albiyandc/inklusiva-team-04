import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum SignupResult { created, invalidRequest, conflict, unavailable, uncertain }

class SignupApi {
  SignupApi._(this._endpoint, this._createClient);

  static const _mitraRoleId = 20;

  static SignupApi? fromConfig({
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
    return SignupApi._(
      uri.replace(path: '$basePath/api/v1/auth/signup'),
      createClient,
    );
  }

  final Uri _endpoint;
  final http.Client Function() _createClient;

  Future<SignupResult> createAccount({
    required String fullName,
    required String email,
    required String password,
  }) async {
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
        'id_user_role': _mitraRoleId,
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
