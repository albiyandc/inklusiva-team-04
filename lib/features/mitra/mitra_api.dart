import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../shared/service_catalog.dart';

class MitraProfile {
  const MitraProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.gender,
    this.bio = '',
    this.bankName = '',
    this.bankAccountNumber = '',
    this.address = '',
    this.verification = '',
    this.photoUrl = '',
    this.availability = 'Tersedia',
    this.latitude = '',
    this.longitude = '',
    this.services = defaultServiceOptions,
  });

  factory MitraProfile.fromJson(Map<String, dynamic> json) {
    final rawServices = json['layanan'];
    final services = rawServices is List && rawServices.isNotEmpty
        ? rawServices
              .whereType<Map<String, dynamic>>()
              .map(ServiceOption.fromJson)
              .toList()
        : defaultServiceOptions;
    return MitraProfile(
      id: int.parse(json['id'].toString()),
      name: json['nama_lengkap'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['no_hp'] as String? ?? '',
      gender: json['jenis_kelamin'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      bankName: json['nama_bank'] as String? ?? '',
      bankAccountNumber: json['nomor_rekening'] as String? ?? '',
      address: json['alamat_domisili'] as String? ?? '',
      verification: json['status_verifikasi'] as String? ?? '',
      photoUrl: json['foto_url'] as String? ?? '',
      availability:
          (json['status_ketersediaan'] as String?)?.trim().isNotEmpty == true
          ? (json['status_ketersediaan'] as String).trim()
          : 'Tersedia',
      latitude: json['latitude'] as String? ?? '',
      longitude: json['longitude'] as String? ?? '',
      services: services,
    );
  }

  final int id;
  final String name;
  final String email;
  final String phone;
  final String gender;
  final String bio;
  final String bankName;
  final String bankAccountNumber;
  final String address;
  final String verification;
  final String photoUrl;
  final String availability;
  final String latitude;
  final String longitude;
  final List<ServiceOption> services;

  bool get isAvailable => availability != 'Tutup sementara';

  Map<String, Object> get fields => {
    'nama_lengkap': name,
    'email': email,
    'no_hp': phone,
    'jenis_kelamin': gender,
    'bio': bio,
    'nama_bank': bankName,
    'nomor_rekening': bankAccountNumber,
    'foto_url': photoUrl,
    'status_ketersediaan': availability,
    'tarif_per_jam': services.firstOrNull?.price ?? 75000,
    'layanan': services.map((s) => s.toJson()).toList(),
  };
}

class MitraApiException implements Exception {
  const MitraApiException(this.status);

  final int status;

  String get message => switch (status) {
    401 => 'Sesi masuk berakhir. Keluar lalu masuk kembali.',
    409 => 'Email atau nomor HP sudah digunakan.',
    400 => 'Periksa kembali informasi yang Anda masukkan.',
    _ => 'Server belum dapat memproses permintaan. Coba lagi.',
  };
}

class MitraApi {
  const MitraApi(this._endpoint, this._createClient);

  final Uri _endpoint;
  final http.Client Function() _createClient;

  Future<MitraProfile?> fetch(int user, String token) => _request(
    'GET',
    '/get-by-user-id',
    token,
    200,
    query: {'id_user': user.toString()},
  );

  Future<MitraProfile> save(
    int user,
    String token,
    MitraProfile profile,
  ) async {
    final creating = profile.id == 0;
    return (await _request(
      creating ? 'POST' : 'PUT',
      creating ? '' : '/${profile.id}',
      token,
      creating ? 201 : 200,
      body: {...profile.fields, if (creating) 'id_user': user},
    ))!;
  }

  Future<MitraProfile> saveLocation(
    int user,
    String token,
    String address,
    String latitude,
    String longitude,
  ) async => (await _request(
    'PUT',
    '/update-lat-long',
    token,
    200,
    body: {
      'id_user': user,
      'alamat_domisili': address,
      'latitude': latitude,
      'longitude': longitude,
    },
  ))!;

  Future<MitraProfile?> _request(
    String method,
    String suffix,
    String token,
    int expected, {
    Map<String, String>? query,
    Map<String, Object>? body,
  }) async {
    final request =
        http.Request(
            method,
            _endpoint.replace(
              path: '${_endpoint.path}$suffix',
              queryParameters: query,
            ),
          )
          ..followRedirects = false
          ..headers.addAll({
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          });
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final client = _createClient();
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      if (method == 'GET' && response.statusCode == 404) return null;
      if (response.statusCode != expected) {
        throw MitraApiException(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      final payload = decoded['data'] ?? decoded;
      if (payload is! Map<String, dynamic>) throw const FormatException();
      return MitraProfile.fromJson(payload);
    } on TimeoutException {
      throw const MitraApiException(0);
    } on http.ClientException {
      throw const MitraApiException(0);
    } on FormatException {
      throw const MitraApiException(0);
    } finally {
      client.close();
    }
  }
}
