import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pijat_netra/app_theme.dart';
import 'package:pijat_netra/features/auth/auth_models.dart';
import 'package:pijat_netra/features/customer/customer_api.dart';
import 'package:pijat_netra/features/customer/customer_location_page.dart';
import 'package:pijat_netra/features/customer/customer_models.dart';
import 'package:pijat_netra/features/customer/location_service.dart';
import 'package:pijat_netra/features/home/home_shell_page.dart';

const _baseUrl = 'https://inklusiva.id/api/go/';

class _FakeLocationService implements LocationService {
  _FakeLocationService(this.result);

  final LocationFetchResult result;

  @override
  Future<LocationFetchResult> fetchCurrentLocation() async => result;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

CustomerProfile _sampleProfile() => const CustomerProfile(
  id: 3,
  idUser: 15,
  kodeCustomer: 'CST00001',
  namaLengkap: 'Budi Santoso',
  email: 'budi@example.com',
  noHp: '081234567890',
  jenisKelamin: 'L',
  alamatDomisili: 'Jl. Lama No. 2',
  totalPesananSelesai: 1,
);

void main() {
  testWidgets(
    'Atur Lokasi Saya fetches GPS, sends PUT /api/v1/customer/update-lat-long, and updates Beranda',
    (tester) async {
      final requests = <http.Request>[];
      final customerApi = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET' &&
              request.url.path.endsWith('/api/v1/mitra')) {
            return http.Response(jsonEncode([]), 200);
          }
          if (request.method == 'PUT' &&
              request.url.path.endsWith('/api/v1/customer/update-lat-long')) {
            return http.Response(
              jsonEncode({
                'id': 3,
                'id_user': 15,
                'kode_customer': 'CST00001',
                'nama_lengkap': 'Budi Santoso',
                'email': 'budi@example.com',
                'no_hp': '081234567890',
                'jenis_kelamin': 'L',
                'latitude': '-6.200000',
                'longitude': '106.816666',
                'alamat_domisili': 'Jl. Melati No. 1',
                'total_pesanan_selesai': 1,
              }),
              200,
            );
          }
          return http.Response('not found', 404);
        }),
      )!;

      final fakeGps = _FakeLocationService(
        const LocationFetchResult.success(
          latitude: '-6.200000',
          longitude: '106.816666',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: HomeShellPage(
            session: UserSession(
              fullName: 'Budi Santoso',
              email: 'budi@example.com',
              phone: '081234567890',
              role: UserRole.pelanggan,
              userId: 15,
              accessToken: 'jwt-customer-token',
              customerProfile: _sampleProfile(),
            ),
            customerApi: customerApi,
            locationService: fakeGps,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('set_location_button')),
      );
      await tester.tap(find.byKey(const ValueKey('set_location_button')));
      await tester.pumpAndSettle();

      expect(find.text('Atur lokasi saya'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('fetch_gps_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fetch_gps_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('gps_success_banner')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('location_alamat_domisili')),
        'Jl. Melati No. 1',
      );
      await tester.tap(find.byKey(const ValueKey('save_location_button')));
      await tester.pumpAndSettle();

      final putReq = requests.firstWhere((r) => r.method == 'PUT');
      expect(
        putReq.url.toString(),
        'https://inklusiva.id/api/go/api/v1/customer/update-lat-long',
      );
      expect(putReq.headers['authorization'], 'Bearer jwt-customer-token');
      expect(jsonDecode(putReq.body), {
        'id_user': 15,
        'latitude': '-6.200000',
        'longitude': '106.816666',
        'alamat_domisili': 'Jl. Melati No. 1',
      });

      expect(find.text('-6.200000, 106.816666'), findsOneWidget);
      expect(find.text('Jl. Melati No. 1'), findsOneWidget);
    },
  );

  for (final (status, expectedText) in [
    (LocationFetchStatus.serviceDisabled, 'Layanan lokasi (GPS) mati'),
    (LocationFetchStatus.permissionDenied, 'Lokasi belum tersedia'),
    (
      LocationFetchStatus.permissionDeniedForever,
      'Izin lokasi ditolak permanen',
    ),
  ]) {
    testWidgets('shows clear guidance when GPS status is $status', (
      tester,
    ) async {
      final api = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient((_) async => http.Response('', 200)),
      )!;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CustomerLocationPage(
            profile: _sampleProfile(),
            accessToken: 'jwt-token',
            customerApi: api,
            locationService: _FakeLocationService(
              LocationFetchResult.failure(status),
            ),
          ),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('fetch_gps_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fetch_gps_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('gps_error_banner')), findsOneWidget);
      expect(find.text(expectedText), findsOneWidget);
    });
  }

  for (final (httpStatus, expectedText) in [
    (400, 'HTTP 400'),
    (404, 'HTTP 404'),
    (401, 'HTTP 401'),
  ]) {
    testWidgets('handles server HTTP $httpStatus on update-lat-long', (
      tester,
    ) async {
      final api = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () =>
            MockClient((_) async => http.Response('error', httpStatus)),
      )!;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CustomerLocationPage(
            profile: _sampleProfile().copyWith(
              latitude: '-6.200000',
              longitude: '106.816666',
            ),
            accessToken: 'jwt-token',
            customerApi: api,
            locationService: _FakeLocationService(
              const LocationFetchResult.success(
                latitude: '-6.200000',
                longitude: '106.816666',
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('save_location_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('location_submit_error_banner')),
        findsOneWidget,
      );
      expect(find.textContaining(expectedText), findsOneWidget);
    });
  }

  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('CustomerLocationPage fits cleanly at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = CustomerApi.fromConfig(
        baseUrl: _baseUrl,
        createClient: () => MockClient((_) async => http.Response('', 200)),
      )!;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: CustomerLocationPage(
            profile: _sampleProfile(),
            accessToken: 'jwt-token',
            customerApi: api,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
