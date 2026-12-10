import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pijat_netra/app_theme.dart';
import 'package:pijat_netra/features/auth/auth_api.dart';
import 'package:pijat_netra/features/auth/login_page.dart';
import 'package:pijat_netra/features/partner_registration/partner_registration_page.dart';
import 'package:pijat_netra/features/partner_registration/signup_api.dart';
import 'package:pijat_netra/main.dart';

const testEmail = 'mitra@example.test';
const testPassword = 'Sandi-uji-only';

void main() {
  test('signup and auth APIs require a valid server URL', () {
    for (final url in ['', 'http://api.example.test']) {
      expect(SignupApi.fromConfig(baseUrl: url), isNull);
      expect(AuthApi.fromConfig(baseUrl: url), isNull);
    }
    expect(
      SignupApi.fromConfig(baseUrl: 'https://api.example.test'),
      isNotNull,
    );
    expect(
      AuthApi.fromConfig(baseUrl: 'https://api.example.test'),
      isNotNull,
    );
  });

  testWidgets('app starts on LoginPage and navigates to PartnerRegistrationPage', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Daftar sebagai mitra'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('open_register_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open_register_button')));
    await tester.pumpAndSettle();
    expect(find.text('Daftar mitra'), findsOneWidget);
    expect(find.byKey(const ValueKey('register_back_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('register_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsWidgets);
  });

  testWidgets('login API sends signin payload and opens Home with API proof', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LoginPage(
          authApi: AuthApi.fromConfig(
            baseUrl: 'https://api.example.test/api/go/',
            createClient: () => MockClient((request) async {
              requests.add(request);
              return http.Response(
                jsonEncode({
                  'access_token': 'jwt-access-token',
                  'refresh_token': 'jwt-refresh-token',
                  'email': testEmail,
                  'full_name': 'Albiyan Mitra',
                  'roles': [
                    {
                      'id_user_assignment': 1,
                      'id_user_role': 20,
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

    await tester.enterText(
      find.byKey(const ValueKey('login_email')),
      testEmail,
    );
    await tester.enterText(
      find.byKey(const ValueKey('login_password')),
      testPassword,
    );
    await tester.tap(find.byKey(const ValueKey('login_submit_button')));
    await tester.pumpAndSettle();

    expect(requests, hasLength(1));
    expect(
      requests.single.url.toString(),
      'https://api.example.test/api/go/api/v1/auth/signin',
    );
    expect(jsonDecode(requests.single.body), {
      'email': testEmail,
      'master_password': testPassword,
    });

    expect(find.text('Beranda terapis'), findsOneWidget);
    expect(find.byKey(const ValueKey('api_login_proof_banner')), findsOneWidget);
    expect(find.text('Berhasil login (HTTP 200)'), findsOneWidget);
    expect(find.textContaining('Token JWT aktif.'), findsOneWidget);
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
            createClient: () => MockClient(
              (_) async => http.Response('unauthorized', 401),
            ),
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
    await tester.tap(find.byKey(const ValueKey('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('HTTP 401'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('demo login opens Pelanggan Home and can log out', (tester) async {
    await tester.pumpWidget(const MyApp(apiBaseUrl: ''));
    await tester.ensureVisible(find.byKey(const ValueKey('demo_login_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demo_login_button')));
    await tester.pumpAndSettle();

    expect(find.text('Waktu untuk\nmerawat diri.'), findsOneWidget);
    expect(find.byKey(const ValueKey('demo_status_banner')), findsOneWidget);
    expect(find.text('Relaksasi tubuh'), findsOneWidget);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Pelanggan contoh'), findsOneWidget);
    expect(find.byKey(const ValueKey('home_tab_back_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home_tab_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('Waktu untuk\nmerawat diri.'), findsOneWidget);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('logout_button')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsWidgets);
  });

  testWidgets('account fields and valid email are required on register', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const PartnerRegistrationPage(),
      ),
    );
    await tapText(tester, 'Lanjutkan');
    expect(find.text('Isi nama lengkap Anda.'), findsOneWidget);
    expect(find.text('Isi alamat email Anda.'), findsOneWidget);
    expect(find.text('Buat kata sandi Anda.'), findsOneWidget);
    await tester.enterText(field('email'), 'bukan-email');
    await tester.pumpAndSettle();
    expect(find.text('Periksa kembali alamat email Anda.'), findsOneWidget);
  });

  testWidgets('review without a server is a local draft', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const PartnerRegistrationPage(),
      ),
    );
    await fillAccount(tester);
    await tapText(tester, 'Lanjutkan');
    expect(find.text('Isi nomor ponsel Anda.'), findsOneWidget);
    expect(find.text('Pilih jenis kelamin Anda.'), findsOneWidget);
    await fillProfile(tester);
    expect(find.text('Tinjau pendaftaran'), findsOneWidget);
    expect(
      find.textContaining('Koneksi server belum dikonfigurasi'),
      findsOneWidget,
    );
    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Perempuan'), findsOneWidget);
    expect(find.text(testPassword), findsNothing);
    expect(find.text('Buat akun mitra'), findsNothing);
    await tapText(tester, 'Ubah data');
    expect(
      tester.widget<TextFormField>(field('email')).controller!.text,
      testEmail,
    );
  });

  testWidgets('signup sends payload once and navigates to Login on CTA', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final requests = <http.Request>[];
    await pumpWithApi(tester, (request) {
      requests.add(request);
      return pending.future;
    });
    await fillAccount(tester);
    await fillProfile(tester);
    expect(requests, isEmpty);
    await tester.tap(find.text('Buat akun mitra'));
    await tester.pump();
    expect(find.text('Membuat akun…'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(requests, hasLength(1));
    final request = requests.single;
    expect(
      request.url.toString(),
      'https://api.example.test/api/go/api/v1/auth/signup',
    );
    expect(request.method, 'POST');
    expect(request.headers['content-type'], 'application/json; charset=utf-8');
    expect(jsonDecode(request.body), {
      'full_name': 'Nama Pengujian',
      'email': testEmail,
      'master_password': testPassword,
      'id_user_role': 20,
    });

    pending.complete(http.Response('', 201));
    await tester.pumpAndSettle();
    expect(find.text('Akun berhasil dibuat'), findsOneWidget);
    expect(find.textContaining('HTTP 201'), findsOneWidget);
    expect(find.text('Perempuan'), findsOneWidget);
    expect(find.text(testPassword), findsNothing);

    await tester.tap(find.byKey(const ValueKey('signup_to_login_button')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsWidgets);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('login_email')))
          .controller!
          .text,
      testEmail,
    );
  });

  for (final (status, error, action) in [
    (400, 'Server menolak data akun', 'Ubah data akun'),
    (409, 'Email ini sudah terdaftar', 'Ubah email'),
    (500, 'Status pembuatan akun belum diketahui', 'Buat akun mitra'),
  ]) {
    testWidgets('server $status shows a useful next action', (tester) async {
      await pumpWithApi(
        tester,
        (_) async => http.Response('backend-only text', status),
      );
      await fillAccount(tester);
      await fillProfile(tester);
      await tapText(tester, 'Buat akun mitra');
      expect(find.textContaining(error), findsOneWidget);
      expect(find.text('backend-only text'), findsNothing);
      expect(find.text('Akun berhasil dibuat'), findsNothing);
      if (status != 500) {
        await tapText(tester, action);
        expect(
          tester.widget<TextFormField>(field('email')).controller!.text,
          testEmail,
        );
      }
    });
  }

  testWidgets('keyboard focus and password visibility work', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const PartnerRegistrationPage(),
      ),
    );
    expect(find.bySemanticsLabel('Nama lengkap'), findsWidgets);
    semantics.dispose();
    await tester.tap(field('name'));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(editable(tester, 'email').focusNode.hasFocus, isTrue);
    await tester.ensureVisible(find.byTooltip('Tampilkan kata sandi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pumpAndSettle();
    expect(editable(tester, 'password').obscureText, isFalse);
    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pumpAndSettle();
    expect(editable(tester, 'password').obscureText, isTrue);
  });

  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('login, home, and registration fit at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp(apiBaseUrl: ''));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('demo_login_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('demo_login_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const PartnerRegistrationPage(),
        ),
      );
      await fillAccount(tester);
      await fillProfile(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Tinjau pendaftaran'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali ke profil'));
      await tester.pumpAndSettle();
      expect(find.text('Perempuan'), findsOneWidget);
    });
  }
}

Finder field(String key) => find.byKey(ValueKey(key));

EditableText editable(WidgetTester tester, String key) =>
    tester.widget<EditableText>(
      find.descendant(of: field(key), matching: find.byType(EditableText)),
    );

Future<void> tapText(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> fillAccount(WidgetTester tester) async {
  await tester.enterText(field('name'), 'Nama Pengujian');
  await tester.enterText(field('email'), testEmail);
  await tester.enterText(field('password'), testPassword);
  await tapText(tester, 'Lanjutkan');
}

Future<void> fillProfile(WidgetTester tester) async {
  await tester.enterText(field('phone'), '0812 3456 7890');
  await tester.pumpAndSettle();
  await tester.ensureVisible(field('gender'));
  await tester.pumpAndSettle();
  await tester.tap(field('gender'));
  await tester.pumpAndSettle();
  await tapText(tester, 'Perempuan');
  await tapText(tester, 'Lanjutkan');
}

Future<void> pumpWithApi(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler,
) => tester.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(),
    home: PartnerRegistrationPage(
      signupApi: SignupApi.fromConfig(
        baseUrl: 'https://api.example.test/api/go/',
        createClient: () => MockClient(handler),
      ),
    ),
  ),
);
