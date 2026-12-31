import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pijat_netra/app_theme.dart';
import 'package:pijat_netra/features/auth/auth_api.dart';
import 'package:pijat_netra/features/auth/login_page.dart';
import 'package:pijat_netra/features/partner_registration/partner_registration_page.dart';
import 'package:pijat_netra/features/partner_registration/signup_api.dart';
import 'package:pijat_netra/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const testEmail = 'mitra@example.test';
const testPassword = 'Sandi-uji-only';

void main() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  test('signup and auth APIs require a valid server URL', () {
    for (final url in ['', 'http://api.example.test']) {
      expect(SignupApi.fromConfig(baseUrl: url), isNull);
      expect(AuthApi.fromConfig(baseUrl: url), isNull);
    }
    expect(
      SignupApi.fromConfig(baseUrl: 'https://api.example.test'),
      isNotNull,
    );
    expect(AuthApi.fromConfig(baseUrl: 'https://api.example.test'), isNotNull);
  });

  testWidgets(
    'app starts on LoginPage and navigates to PartnerRegistrationPage',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.text('Masuk'), findsWidgets);
      expect(find.byKey(const ValueKey('role_pelanggan')), findsOneWidget);
      expect(find.byKey(const ValueKey('role_terapis')), findsOneWidget);
      expect(find.byKey(const ValueKey('role_pengelola')), findsNothing);
      final customerRoleSize = tester.getSize(
        find.byKey(const ValueKey('role_pelanggan')),
      );
      final mitraRoleSize = tester.getSize(
        find.byKey(const ValueKey('role_terapis')),
      );
      final roleRowSize = tester.getSize(
        find.byKey(const ValueKey('login_role_choices')),
      );
      expect(customerRoleSize.width, closeTo(mitraRoleSize.width, 1));
      expect(
        customerRoleSize.width + mitraRoleSize.width + 8,
        closeTo(roleRowSize.width, 1),
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('login_register_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('login_register_button')));
      await tester.pumpAndSettle();
      expect(find.text('Daftar sebagai pelanggan'), findsOneWidget);
      expect(find.text('Daftar sebagai mitra'), findsOneWidget);
      await tapText(tester, 'Kembali');
      await tapText(tester, 'Masuk');

      await tapText(tester, 'Kembali');
      await tapText(tester, 'Buat akun');
      expect(find.text('Daftar sebagai mitra'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('open_register_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open_register_button')));
      await tester.pumpAndSettle();
      expect(find.text('Siapa nama lengkapmu?'), findsOneWidget);
      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Kembali');
      expect(find.text('Masuk'), findsWidgets);
    },
  );

  testWidgets('Mitra login opens the matching API profile', (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LoginPage(
          authApi: AuthApi.fromConfig(
            baseUrl: 'https://api.example.test/api/go/',
            createClient: () => MockClient((request) async {
              requests.add(request);
              if (request.url.path.endsWith('/get-by-user-id')) {
                return http.Response(
                  jsonEncode({
                    'id': 81,
                    'nama_lengkap': 'Albiyan Mitra',
                    'no_hp': '081234567890',
                    'jenis_kelamin': 'L',
                    'nama_bank': 'BCA',
                    'nomor_rekening': '1234789304358',
                    'status_verifikasi': 'pending',
                  }),
                  200,
                );
              }
              return http.Response(
                jsonEncode({
                  'access_token': 'jwt-access-token',
                  'id_user': 27,
                  'email': testEmail,
                  'full_name': 'Albiyan Mitra',
                  'roles': [
                    {
                      'id_user_assignment': 1,
                      'id_user_role': 37,
                      'user_role': 'Mitra',
                    },
                  ],
                }),
                200,
              );
            }),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('role_terapis')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('login_email')),
      testEmail,
    );
    await tester.enterText(
      find.byKey(const ValueKey('login_password')),
      testPassword,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('login_submit_button')),
    );
    await tester.tap(find.byKey(const ValueKey('login_submit_button')));
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(
      requests.first.url.toString(),
      'https://api.example.test/api/go/api/v1/auth/signin',
    );
    expect(jsonDecode(requests.first.body), {
      'email': testEmail,
      'master_password': testPassword,
    });

    expect(requests.last.url.queryParameters, {'id_user': '27'});
    expect(find.text('Beranda Mitra'), findsOneWidget);
    expect(find.text('Verifikasi: Menunggu'), findsOneWidget);
  });

  testWidgets('login 401 shows HTTP status error and stays on LoginPage', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LoginPage(
          authApi: AuthApi.fromConfig(
            baseUrl: 'https://api.example.test/api/go/',
            createClient: () =>
                MockClient((_) async => http.Response('unauthorized', 401)),
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('login_email')),
      testEmail,
    );
    await tester.enterText(
      find.byKey(const ValueKey('login_password')),
      'salah',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('login_submit_button')),
    );
    await tester.tap(find.byKey(const ValueKey('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('HTTP 401'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('demo login opens Pelanggan Home and can log out', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(apiBaseUrl: ''));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('demo_login_button')),
      110,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demo_login_button')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih mitra pijat'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('customer_demo_book_button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('customer_nav_settings')));
    await tester.pumpAndSettle();
    expect(find.text('Pelanggan contoh'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('customer_edit_profile_button')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('customer_edit_name')),
      'Pelanggan Contoh Baru',
    );
    await tester.enterText(
      find.byKey(const ValueKey('customer_edit_email')),
      'pelanggan.baru@example.id',
    );
    await tester.enterText(
      find.byKey(const ValueKey('customer_edit_phone')),
      '081234567890',
    );
    await tester.tap(find.byKey(const ValueKey('customer_edit_gender')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laki-laki').last);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('customer_profile_save_button')),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.tap(
      find.byKey(const ValueKey('customer_profile_save_button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pelanggan Contoh Baru'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('customer_update_location_button')),
    );
    await tester.tap(
      find.byKey(const ValueKey('customer_update_location_button')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('customer_local_location_address')),
      'Jalan Contoh No. 12',
    );
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('customer_local_location_save_button')),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.tap(
      find.byKey(const ValueKey('customer_local_location_save_button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jalan Contoh No. 12'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer_nav_home')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih mitra pijat'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('customer_nav_settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('logout_button')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsWidgets);
  });

  testWidgets('registration validates each step and keeps values on back', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PartnerRegistrationPage()));
    await tapText(tester, 'Lanjutkan');
    expect(find.text('Isi nama lengkap Anda.'), findsOneWidget);
    await tester.enterText(field('name'), 'Nama Pengujian');
    await tapText(tester, 'Lanjutkan');
    await tester.enterText(field('email'), 'bukan-email');
    await tapText(tester, 'Lanjutkan');
    expect(find.text('Periksa kembali alamat email Anda.'), findsOneWidget);
    await tester.enterText(field('email'), testEmail);
    await tapText(tester, 'Kembali');
    expect(
      tester.widget<TextFormField>(field('name')).controller!.text,
      'Nama Pengujian',
    );
    await tapText(tester, 'Lanjutkan');
    expect(
      tester.widget<TextFormField>(field('email')).controller!.text,
      testEmail,
    );
    await tapText(tester, 'Lanjutkan');
    expect(
      find.textContaining('Koneksi server belum dikonfigurasi'),
      findsOneWidget,
    );
  });

  testWidgets('signup sends the configured role once and prefills login', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final requests = <http.Request>[];
    await pumpWithApi(tester, (request) {
      requests.add(request);
      return pending.future;
    });
    await fillRegistration(tester);
    await tester.enterText(field('confirmation'), 'beda');
    await tapText(tester, 'Buat akun mitra');
    expect(find.text('Ulangi kata sandi yang sama.'), findsOneWidget);
    expect(requests, isEmpty);
    await tester.enterText(field('confirmation'), testPassword);
    await tester.tap(find.text('Buat akun mitra'));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Membuat akun…'),
          )
          .onPressed,
      isNull,
    );
    expect(requests, hasLength(1));
    expect(requests.single.url.path, '/api/go/api/v1/auth/signup');
    expect(jsonDecode(requests.single.body), {
      'full_name': 'Nama Pengujian',
      'email': testEmail,
      'master_password': testPassword,
      'id_user_role': 37,
    });
    pending.complete(http.Response('', 201));
    await tester.pumpAndSettle();
    expect(find.textContaining('HTTP 201'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(field('login_email')).controller!.text,
      testEmail,
    );
  });

  testWidgets('signup conflict returns to the email step with data retained', (
    tester,
  ) async {
    await pumpWithApi(tester, (_) async => http.Response('', 409));
    await fillRegistration(tester);
    await tapText(tester, 'Buat akun mitra');
    expect(find.textContaining('Email ini sudah terdaftar'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(field('email')).controller!.text,
      testEmail,
    );
  });

  testWidgets(
    'narrow registration supports 200% text and visible password toggle',
    (tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: const PartnerRegistrationPage(),
        ),
      );
      await fillRegistration(tester);
      await tester.ensureVisible(find.byTooltip('Tampilkan kata sandi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Mitra signup without a separate role does not contact the server',
    () async {
      final api = SignupApi.fromConfig(
        baseUrl: 'https://api.example.test',
        mitraRoleId: 20,
        createClient: () => throw StateError('Unexpected network request'),
      )!;
      expect(
        await api.createAccount(
          fullName: 'Nama',
          email: testEmail,
          password: testPassword,
        ),
        SignupResult.roleNotConfigured,
      );
    },
  );
}

Finder field(String key) => find.byKey(ValueKey(key));

Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> fillRegistration(WidgetTester tester) async {
  await tester.enterText(field('name'), 'Nama Pengujian');
  await tapText(tester, 'Lanjutkan');
  await tester.enterText(field('email'), testEmail);
  await tapText(tester, 'Lanjutkan');
  await tester.enterText(field('password'), testPassword);
  await tester.ensureVisible(field('confirmation'));
  await tester.enterText(field('confirmation'), testPassword);
}

Future<void> pumpWithApi(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler,
) => tester.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(),
    home: PartnerRegistrationPage(
      authApi: AuthApi.fromConfig(baseUrl: 'https://api.example.test/api/go/'),
      signupApi: SignupApi.fromConfig(
        baseUrl: 'https://api.example.test/api/go/',
        mitraRoleId: 37,
        createClient: () => MockClient(handler),
      ),
    ),
  ),
);
