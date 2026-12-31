import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pijat_netra/features/auth/auth_models.dart';
import 'package:pijat_netra/features/customer/location_service.dart';
import 'package:pijat_netra/features/mitra/mitra_api.dart';
import 'package:pijat_netra/features/mitra/mitra_page.dart';
import 'package:pijat_netra/features/mitra/motion/mitra_motion.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  testWidgets(
    'Mitra creates a profile, retries denied GPS and edits a profile',
    (tester) async {
      final requests = <http.Request>[];
      final service = _Location();
      final api = MitraApi(
        Uri.parse('https://example.test/api/v1/mitra'),
        () => MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET') return http.Response('', 404);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'data': {
                'id': 43,
                'nama_lengkap': 'Mitra Pengujian',
                'email': 'mitra@example.test',
                'no_hp': '081234567890',
                'jenis_kelamin': 'L',
                'nama_bank': body['nama_bank'] ?? 'BCA',
                'nomor_rekening': body['nomor_rekening'] ?? '1234789304358',
                'status_verifikasi': 'pending',
                ...body,
              },
            }),
            request.method == 'POST' ? 201 : 200,
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MitraPage(
            session: const UserSession(
              fullName: 'Mitra Pengujian',
              email: 'mitra@example.test',
              phone: '',
              role: UserRole.terapis,
              userId: 19,
              accessToken: 'mock-token',
            ),
            onLogout: () {},
            locationService: service,
            api: api,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, 'Lengkapi profil');
      await press(tester, 'Simpan profil');
      expect(find.textContaining('Nomor HP harus berisi'), findsOneWidget);
      expect(find.text('Isi nama bank.'), findsOneWidget);
      expect(find.text('Isi nomor rekening.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(2), '081234567890');
      await press(tester, 'Jenis kelamin');
      await press(tester, 'Laki-laki');
      await tester.enterText(
        find.byKey(const ValueKey('mitra_bank_name')),
        'BCA',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mitra_bank_account_number')),
        '1234789304358',
      );
      await press(tester, 'Simpan profil');
      expect(jsonDecode(requests[1].body)['nama_bank'], 'BCA');
      expect(jsonDecode(requests[1].body)['nomor_rekening'], '1234789304358');
      expect(find.text('Atur lokasi'), findsOneWidget);
      expect(jsonDecode(requests[1].body)['id_user'], 19);
      await tester.enterText(find.byType(TextFormField), 'Alamat Uji No. 8');
      await press(tester, 'Ambil dari GPS perangkat');
      expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);
      expect(requests, hasLength(2));
      service.allowed = true;
      await press(tester, 'Ambil dari GPS perangkat');
      await press(tester, 'Simpan lokasi');
      expect(requests[2].url.path, '/api/v1/mitra/update-lat-long');
      expect(jsonDecode(requests[2].body), {
        'id_user': 19,
        'alamat_domisili': 'Alamat Uji No. 8',
        'latitude': '-6.2',
        'longitude': '106.8',
      });
      expect(find.text('Lokasi tersimpan'), findsOneWidget);
      await press(tester, 'Ke beranda Mitra');
      expect(find.text('Verifikasi: Menunggu'), findsOneWidget);
      await press(tester, 'Pengaturan');
      await press(tester, 'Edit profil');
      await tester.enterText(
        find.byKey(const ValueKey('mitra_bio')),
        'Pijat relaksasi',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mitra_bank_name')),
        'Mandiri',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mitra_bank_account_number')),
        '9876543210',
      );
      await press(tester, 'Simpan profil');
      expect(requests.last.method, 'PUT');
      expect(requests.last.url.path, '/api/v1/mitra/43');
      expect(jsonDecode(requests.last.body)['bio'], 'Pijat relaksasi');
      expect(jsonDecode(requests.last.body)['nama_bank'], 'Mandiri');
      expect(jsonDecode(requests.last.body)['nomor_rekening'], '9876543210');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'status transition respects the platform reduced motion setting',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: MitraStatusTransition(child: Text('Selesai')),
          ),
        ),
      );
      expect(find.byType(AnimatedSwitcher), findsNothing);
      expect(find.text('Selesai'), findsOneWidget);
    },
  );
}

Future<void> press(WidgetTester tester, String label) async {
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(
    tester.element(find.text(label)),
    alignment: .5,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

class _Location implements LocationService {
  bool allowed = false;

  @override
  Future<LocationFetchResult> fetchCurrentLocation() async => allowed
      ? const LocationFetchResult.success(latitude: '-6.2', longitude: '106.8')
      : const LocationFetchResult.failure(LocationFetchStatus.permissionDenied);

  @override
  Future<bool> openAppSettings() async => false;

  @override
  Future<bool> openLocationSettings() async => false;
}
