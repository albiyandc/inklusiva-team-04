import '../shared/service_catalog.dart';

class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.idUser,
    required this.kodeCustomer,
    required this.namaLengkap,
    required this.email,
    required this.noHp,
    required this.jenisKelamin,
    this.bio = '',
    this.alamatDomisili = '',
    this.latitude = '',
    this.longitude = '',
    this.totalPesananSelesai = 0,
    this.statusVerifikasi = '',
  });

  factory CustomerProfile.fromJson(Map<String, dynamic> json) {
    final map = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return CustomerProfile(
      id: _asInt(map['id']),
      idUser: _asInt(map['id_user']),
      kodeCustomer: _asString(map['kode_customer']),
      namaLengkap: _asString(map['nama_lengkap']),
      email: _asString(map['email']),
      noHp: _asString(map['no_hp']),
      jenisKelamin: _asString(map['jenis_kelamin']),
      bio: _asString(map['bio']),
      alamatDomisili: _asString(map['alamat_domisili']),
      latitude: _asString(map['latitude']),
      longitude: _asString(map['longitude']),
      totalPesananSelesai: _asInt(map['total_pesanan_selesai']),
      statusVerifikasi: _asString(map['status_verifikasi']),
    );
  }

  final int id;
  final int idUser;
  final String kodeCustomer;
  final String namaLengkap;
  final String email;
  final String noHp;
  final String jenisKelamin;
  final String bio;
  final String alamatDomisili;
  final String latitude;
  final String longitude;
  final int totalPesananSelesai;
  final String statusVerifikasi;

  bool get hasCoordinates => latitude.isNotEmpty && longitude.isNotEmpty;

  CustomerProfile copyWith({
    String? alamatDomisili,
    String? latitude,
    String? longitude,
  }) {
    return CustomerProfile(
      id: id,
      idUser: idUser,
      kodeCustomer: kodeCustomer,
      namaLengkap: namaLengkap,
      email: email,
      noHp: noHp,
      jenisKelamin: jenisKelamin,
      bio: bio,
      alamatDomisili: alamatDomisili ?? this.alamatDomisili,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      totalPesananSelesai: totalPesananSelesai,
      statusVerifikasi: statusVerifikasi,
    );
  }

  String get genderLabel => switch (jenisKelamin.toUpperCase()) {
    'L' => 'Laki-laki',
    'P' => 'Perempuan',
    _ => jenisKelamin,
  };
}

class CreateCustomerPayload {
  const CreateCustomerPayload({
    required this.idUser,
    required this.namaLengkap,
    required this.email,
    required this.noHp,
    required this.jenisKelamin,
    this.bio = '',
    this.alamatDomisili = '',
  });

  final int idUser;
  final String namaLengkap;
  final String email;
  final String noHp;
  final String jenisKelamin;
  final String bio;
  final String alamatDomisili;

  Map<String, dynamic> toJson() => {
    'id_user': idUser,
    'nama_lengkap': namaLengkap,
    'email': email,
    'no_hp': noHp,
    'jenis_kelamin': jenisKelamin,
    'bio': bio,
    'alamat_domisili': alamatDomisili,
  };
}

class UpdateCustomerLocationPayload {
  const UpdateCustomerLocationPayload({
    required this.idUser,
    required this.latitude,
    required this.longitude,
    required this.alamatDomisili,
  });

  final int idUser;
  final String latitude;
  final String longitude;
  final String alamatDomisili;

  Map<String, dynamic> toJson() => {
    'id_user': idUser,
    'latitude': latitude,
    'longitude': longitude,
    'alamat_domisili': alamatDomisili,
  };
}

class MitraSummary {
  const MitraSummary({
    required this.id,
    required this.namaLengkap,
    required this.ratingRataRata,
    required this.tarifPerJam,
    this.statusKetersediaan = 'Tersedia',
    this.bio = '',
    this.fotoUrl = '',
    this.alamatDomisili = '',
    this.latitude = '',
    this.longitude = '',
    this.services = defaultServiceOptions,
  });

  factory MitraSummary.fromJson(Map<String, dynamic> json) {
    final rawServices = json['layanan'];
    final parsedServices = rawServices is List && rawServices.isNotEmpty
        ? rawServices
              .whereType<Map<String, dynamic>>()
              .map(ServiceOption.fromJson)
              .toList()
        : defaultServiceOptions;
    final rawTarif = _asDouble(json['tarif_per_jam']);
    return MitraSummary(
      id: _asInt(json['id']),
      namaLengkap: _asString(json['nama_lengkap']),
      ratingRataRata: _asDouble(json['rating_rata_rata']),
      tarifPerJam: rawTarif > 0
          ? rawTarif
          : (parsedServices.firstOrNull?.price ?? 75000).toDouble(),
      statusKetersediaan: _asString(json['status_ketersediaan']).isNotEmpty
          ? _asString(json['status_ketersediaan'])
          : 'Tersedia',
      bio: _asString(json['bio']),
      fotoUrl: _asString(json['foto_url']),
      alamatDomisili: _asString(json['alamat_domisili']),
      latitude: _asString(json['latitude']),
      longitude: _asString(json['longitude']),
      services: parsedServices,
    );
  }

  final int id;
  final String namaLengkap;
  final double ratingRataRata;
  final double tarifPerJam;
  final String statusKetersediaan;
  final String bio;
  final String fotoUrl;
  final String alamatDomisili;
  final String latitude;
  final String longitude;
  final List<ServiceOption> services;

  bool get isAvailable => statusKetersediaan != 'Tutup sementara';
}

class MitraBankDetails {
  const MitraBankDetails({required this.bankName, required this.accountNumber});

  factory MitraBankDetails.fromJson(Map<String, dynamic> json) =>
      MitraBankDetails(
        bankName: _asString(json['nama_bank']),
        accountNumber: _asString(json['nomor_rekening']),
      );

  final String bankName;
  final String accountNumber;

  String get formattedAccount => '$bankName - $accountNumber';
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}

double _asDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0;
  return 0;
}

String _asString(Object? value) => value == null ? '' : value.toString().trim();
