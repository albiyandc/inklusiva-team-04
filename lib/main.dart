import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'app_theme.dart';
import 'features/auth/auth_api.dart';
import 'features/auth/login_page.dart';
import 'features/customer/customer_api.dart';
import 'features/partner_registration/signup_api.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.apiBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: '/local',
    ),
  });

  final String apiBaseUrl;

  @override
  Widget build(BuildContext context) {
    final base = apiBaseUrl == '/local'
        ? (kIsWeb
              ? Uri.base.resolve('/local').toString()
              : 'http://localhost:8083/local')
        : apiBaseUrl;
    return MaterialApp(
      title: '$appName | Layanan dari Rekan Difabel',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: LoginPage(
        restoreSession: apiBaseUrl != '/local',
        authApi: AuthApi.fromConfig(baseUrl: base),
        signupApi: SignupApi.fromConfig(
          baseUrl: base,
          mitraRoleId: apiBaseUrl == '/local'
              ? 30
              : const int.fromEnvironment('MITRA_ROLE_ID'),
        ),
        customerApi: CustomerApi.fromConfig(baseUrl: base),
      ),
    );
  }
}
