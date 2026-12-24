import 'package:flutter/material.dart';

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
      defaultValue: 'https://inklusiva.id/api/go',
    ),
  });

  final String apiBaseUrl;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '$appName | Layanan dari Rekan Difabel',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: LoginPage(
        restoreSession: true,
        authApi: AuthApi.fromConfig(baseUrl: apiBaseUrl),
        signupApi: SignupApi.fromConfig(baseUrl: apiBaseUrl),
        customerApi: CustomerApi.fromConfig(baseUrl: apiBaseUrl),
      ),
    );
  }
}
