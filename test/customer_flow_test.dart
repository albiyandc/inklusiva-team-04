import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pijat_netra/app_theme.dart';
import 'package:pijat_netra/features/auth/auth_api.dart';
import 'package:pijat_netra/features/auth/auth_models.dart';
import 'package:pijat_netra/features/auth/login_page.dart';
import 'package:pijat_netra/features/customer/complete_customer_profile_page.dart';
import 'package:pijat_netra/features/customer/customer_api.dart';
import 'package:pijat_netra/features/customer/customer_registration_page.dart';
import 'package:pijat_netra/features/partner_registration/signup_api.dart';

const _baseUrl = 'https://inklusiva.id/api/go/';
const _customerEmail = 'budi@example.com';
const _customerPassword = 'password123';

void main() {
  testWidgets(
    'customer registration validates fields and submits id_user_role 20',
    (tester) async {
      final requests = <http.Request>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CustomerRegistrationPage(
            signupApi: SignupApi.fromConfig(
              baseUrl: _baseUrl,
              createClient: () => MockClient((request) async {
                requests.add(request);
                return http.Response('', 201);
              }),
            ),
          ),
        ),
      );

      Future<void> advance(double progress) async {
        await tester.tap(find.byKey(const ValueKey('cust_reg_submit_button')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .value,
          progress,
        );
      }

      await advance(.5);
      expect(find.text('Isi nama lengkap Anda.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('cust_reg_name')),
        'Budi Santoso',
      );
      await advance(.75);
      await advance(.75);
      expect(find.text('Isi alamat email Anda.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('cust_reg_email')),
        _customerEmail,
      );
      await advance(1);
      await advance(1);
      expect(find.text('Isi kata sandi Anda.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('cust_reg_password')),
        _customerPassword,
      );
      await tester.enterText(
        find.byKey(const ValueKey('cust_reg_confirm_password')),
        'berbeda123',
      );
      await tester.tap(find.byKey(const ValueKey('cust_reg_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('cust_reg_confirm_password')),
        _customerPassword,
      );
      await tester.tap(find.byKey(const ValueKey('cust_reg_submit_button')));
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      expect(
        requests.single.url.toString(),
        'https://inklusiva.id/api/go/api/v1/auth/signup',
      );
      expect(jsonDecode(requests.single.body), {
        'email': _customerEmail,
        'full_name': 'Budi Santoso',
        'master_password': _customerPassword,
        'id_user_role': 20,
      });
      expect(find.text('Masuk'), findsWidgets);
    },
  );

  testWidgets(
    'pelanggan login checks exact email user id, redirects to CompleteCustomerProfilePage on 404, and posts /api/v1/customer on submit',
    (tester) async {
      final customerRequests = <http.Request>[];
      final customerApi = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient((request) async {
          customerRequests.add(request);
          final path = request.url.path;
          if (request.method == 'GET' && path.endsWith('/api/v1/users')) {
            return http.Response(
              jsonEncode([
                {'id': 9, 'email': 'budi.other@example.com'},
                {'id': 15, 'email': _customerEmail},
              ]),
              200,
            );
          }
          if (request.method == 'GET' &&
              path.endsWith('/api/v1/customer/get-by-user-id')) {
            return http.Response(
              jsonEncode({'message': 'data customer tidak ditemukan'}),
              404,
            );
          }
          if (request.method == 'POST' && path.endsWith('/api/v1/customer')) {
            return http.Response(
              jsonEncode({
                'id': 3,
                'id_user': 15,
                'kode_customer': 'CST00001',
                'nama_lengkap': 'Budi Santoso',
                'email': _customerEmail,
                'no_hp': '081234567890',
                'jenis_kelamin': 'L',
                'bio': 'Butuh pijat untuk nyeri punggung',
                'alamat_domisili': 'Jl. Melati No. 1',
                'total_pesanan_selesai': 0,
              }),
              201,
            );
          }
          if (request.method == 'GET' && path.endsWith('/api/v1/mitra')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 1,
                    'nama_lengkap': 'Siti Aminah',
                    'rating_rata_rata': 4.8,
                    'tarif_per_jam': 120000,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('not found', 404);
        }),
      );

      final authApi = AuthApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient((_) async {
          return http.Response(
            jsonEncode({
              'access_token': 'jwt-customer-token',
              'refresh_token': 'jwt-refresh-token',
              'email': _customerEmail,
              'full_name': 'Budi Santoso',
              'roles': [
                {
                  'id_user_assignment': 1,
                  'id_user_role': 20,
                  'user_role': 'Pelanggan',
                },
              ],
            }),
            200,
          );
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: LoginPage(authApi: authApi, customerApi: customerApi),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('login_email')),
        _customerEmail,
      );
      await tester.enterText(
        find.byKey(const ValueKey('login_password')),
        _customerPassword,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('login_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('login_submit_button')));
      await tester.pumpAndSettle();

      // Redirected to CompleteCustomerProfilePage with prefilled name and email.
      expect(find.text('Lengkapi data pelanggan'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('customer_nama_lengkap')),
            )
            .controller!
            .text,
        'Budi Santoso',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('customer_email')))
            .controller!
            .text,
        _customerEmail,
      );

      // Invalid phone letters should fail validation.
      await tester.enterText(
        find.byKey(const ValueKey('customer_no_hp')),
        '0812-abc',
      );
      await tester.tap(
        find.byKey(const ValueKey('complete_profile_submit_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Nomor HP hanya boleh berisi angka'),
        findsOneWidget,
      );
      expect(find.text('Pilih jenis kelamin Anda.'), findsOneWidget);

      // Fill valid values and submit.
      await tester.enterText(
        find.byKey(const ValueKey('customer_no_hp')),
        '081234567890',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('gender_L')));
      await tester.tap(find.byKey(const ValueKey('gender_L')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('customer_bio')),
        'Butuh pijat untuk nyeri punggung',
      );
      await tester.enterText(
        find.byKey(const ValueKey('customer_alamat_domisili')),
        'Jl. Melati No. 1',
      );
      await tester.tap(
        find.byKey(const ValueKey('complete_profile_submit_button')),
      );
      await tester.pumpAndSettle();

      final postReq = customerRequests.firstWhere(
        (r) => r.method == 'POST' && r.url.path.endsWith('/api/v1/customer'),
      );
      expect(
        postReq.url.toString(),
        'https://inklusiva.id/api/go/api/v1/customer',
      );
      expect(jsonDecode(postReq.body), {
        'id_user': 15,
        'nama_lengkap': 'Budi Santoso',
        'email': _customerEmail,
        'no_hp': '081234567890',
        'jenis_kelamin': 'L',
        'bio': 'Butuh pijat untuk nyeri punggung',
        'alamat_domisili': 'Jl. Melati No. 1',
      });

      // Landed on Beranda Pelanggan with profile summary and mitra list.
      expect(find.text('Halo, Budi Santoso'), findsOneWidget);
      expect(find.textContaining('CST00001'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('Jl. Melati No. 1'), findsOneWidget);
      expect(find.text('Siti Aminah'), findsOneWidget);
      expect(find.textContaining('Rp120.000 / jam'), findsOneWidget);
    },
  );

  testWidgets(
    'complete profile handles 409 phone conflict on the phone field',
    (tester) async {
      final customerApi = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient(
          (_) async =>
              http.Response(jsonEncode({'error': 'no_hp already exists'}), 409),
        ),
      )!;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CompleteCustomerProfilePage(
            session: const UserSession(
              fullName: 'Budi Santoso',
              email: _customerEmail,
              phone: '',
              role: UserRole.pelanggan,
              accessToken: 'jwt-token',
            ),
            userId: 15,
            customerApi: customerApi,
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('customer_no_hp')),
        '081234567890',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('gender_P')));
      await tester.tap(find.byKey(const ValueKey('gender_P')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('complete_profile_submit_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Nomor HP ini sudah digunakan pelanggan lain.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('complete_profile_error_banner')),
        findsOneWidget,
      );
    },
  );

  testWidgets('complete profile handles 400 invalid request', (tester) async {
    final customerApi = CustomerApi.fromConfig(
      baseUrl: _baseUrl,
      createClient: () => MockClient(
        (_) async =>
            http.Response(jsonEncode({'error': 'unknown id_user'}), 400),
      ),
    )!;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: CompleteCustomerProfilePage(
          session: const UserSession(
            fullName: 'Budi Santoso',
            email: _customerEmail,
            phone: '',
            role: UserRole.pelanggan,
            accessToken: 'jwt-token',
          ),
          userId: 999,
          customerApi: customerApi,
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('customer_no_hp')),
      '081234567890',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('gender_L')));
    await tester.tap(find.byKey(const ValueKey('gender_L')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('complete_profile_submit_button')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('HTTP 400'), findsOneWidget);
  });

  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('CompleteCustomerProfilePage fits cleanly at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final customerApi = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient((_) async => http.Response('', 201)),
      )!;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CompleteCustomerProfilePage(
            session: const UserSession(
              fullName: 'Budi Santoso',
              email: _customerEmail,
              phone: '',
              role: UserRole.pelanggan,
            ),
            userId: 15,
            customerApi: customerApi,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
