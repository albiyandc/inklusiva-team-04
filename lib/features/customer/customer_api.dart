import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'customer_models.dart';

enum UserLookupStatus { found, notFound, unauthorized, unavailable }

class UserLookupOutcome {
  const UserLookupOutcome._({
    required this.status,
    this.userId,
    this.httpStatus,
  });

  const UserLookupOutcome.found(int userId)
    : this._(status: UserLookupStatus.found, userId: userId, httpStatus: 200);

  const UserLookupOutcome.failure(UserLookupStatus status, {int? httpStatus})
    : this._(status: status, httpStatus: httpStatus);

  final UserLookupStatus status;
  final int? userId;
  final int? httpStatus;
}

enum CustomerLookupStatus { found, notFound, unauthorized, unavailable }

class CustomerLookupOutcome {
  const CustomerLookupOutcome._({
    required this.status,
    this.profile,
    this.httpStatus,
  });

  const CustomerLookupOutcome.found(CustomerProfile profile)
    : this._(
        status: CustomerLookupStatus.found,
        profile: profile,
        httpStatus: 200,
      );

  const CustomerLookupOutcome.failure(
    CustomerLookupStatus status, {
    int? httpStatus,
  }) : this._(status: status, httpStatus: httpStatus);

  final CustomerLookupStatus status;
  final CustomerProfile? profile;
  final int? httpStatus;
}

enum CreateCustomerStatus { created, invalidRequest, conflict, unavailable }

enum CustomerConflictField { email, phone, both, unknown }

class CreateCustomerOutcome {
  const CreateCustomerOutcome._({
    required this.status,
    this.profile,
    this.conflictField,
    this.httpStatus,
  });

  const CreateCustomerOutcome.created(CustomerProfile profile)
    : this._(
        status: CreateCustomerStatus.created,
        profile: profile,
        httpStatus: 201,
      );

  const CreateCustomerOutcome.conflict(
    CustomerConflictField field, {
    int? httpStatus = 409,
  }) : this._(
         status: CreateCustomerStatus.conflict,
         conflictField: field,
         httpStatus: httpStatus,
       );

  const CreateCustomerOutcome.failure(
    CreateCustomerStatus status, {
    int? httpStatus,
  }) : this._(status: status, httpStatus: httpStatus);

  final CreateCustomerStatus status;
  final CustomerProfile? profile;
  final CustomerConflictField? conflictField;
  final int? httpStatus;
}

enum UpdateLocationStatus {
  updated,
  invalidRequest,
  unauthorized,
  notFound,
  unavailable,
}

class UpdateLocationOutcome {
  const UpdateLocationOutcome._({
    required this.status,
    this.profile,
    this.httpStatus,
  });

  const UpdateLocationOutcome.updated(CustomerProfile? profile)
    : this._(
        status: UpdateLocationStatus.updated,
        profile: profile,
        httpStatus: 200,
      );

  const UpdateLocationOutcome.failure(
    UpdateLocationStatus status, {
    int? httpStatus,
  }) : this._(status: status, httpStatus: httpStatus);

  final UpdateLocationStatus status;
  final CustomerProfile? profile;
  final int? httpStatus;
}

enum MitraListStatus { loaded, unauthorized, unavailable }

class MitraListOutcome {
  const MitraListOutcome._({
    required this.status,
    this.items = const [],
    this.httpStatus,
  });

  const MitraListOutcome.loaded(List<MitraSummary> items)
    : this._(status: MitraListStatus.loaded, items: items, httpStatus: 200);

  const MitraListOutcome.failure(MitraListStatus status, {int? httpStatus})
    : this._(status: status, httpStatus: httpStatus);

  final MitraListStatus status;
  final List<MitraSummary> items;
  final int? httpStatus;
}

class CustomerApi {
  CustomerApi._(this._baseUri, this._basePath, this._createClient);

  static CustomerApi? fromConfig({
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
    final local = const [
      'localhost',
      '127.0.0.1',
      '::1',
      '10.0.2.2',
    ].contains(uri.host);
    if (uri.scheme != 'https' && !(uri.scheme == 'http' && local)) return null;

    final basePath = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return CustomerApi._(uri, basePath, createClient);
  }

  final Uri _baseUri;
  final String _basePath;
  Uri? get localRoot => _basePath == '/local' ? _endpoint('/api/v1/') : null;
  final http.Client Function() _createClient;

  Uri _endpoint(String path, [Map<String, String>? queryParameters]) => _baseUri
      .replace(path: '$_basePath$path', queryParameters: queryParameters);

  Future<UserLookupOutcome> findUserIdByEmail({
    required String email,
    required String accessToken,
  }) async {
    final targetEmail = email.trim().toLowerCase();
    final uri = _endpoint('/api/v1/users', {'Search': email.trim()});
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      });

    final client = _createClient();
    try {
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final bodyText = await streamed.stream.bytesToString();
      final status = streamed.statusCode;

      if (status == 401) {
        return const UserLookupOutcome.failure(
          UserLookupStatus.unauthorized,
          httpStatus: 401,
        );
      }
      if (status != 200) {
        return UserLookupOutcome.failure(
          UserLookupStatus.unavailable,
          httpStatus: status,
        );
      }

      final decoded = jsonDecode(bodyText);
      final list = _extractList(decoded, const ['data', 'items', 'users']);
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final itemEmail = (item['email'] as String? ?? '').trim().toLowerCase();
        if (itemEmail == targetEmail) {
          final rawId = item['id'];
          final id = rawId is int
              ? rawId
              : rawId is num
              ? rawId.toInt()
              : int.tryParse(rawId?.toString() ?? '');
          if (id != null && id > 0) {
            return UserLookupOutcome.found(id);
          }
        }
      }
      return const UserLookupOutcome.failure(
        UserLookupStatus.notFound,
        httpStatus: 200,
      );
    } on TimeoutException {
      return const UserLookupOutcome.failure(UserLookupStatus.unavailable);
    } on http.ClientException {
      return const UserLookupOutcome.failure(UserLookupStatus.unavailable);
    } on FormatException {
      return const UserLookupOutcome.failure(UserLookupStatus.unavailable);
    } finally {
      client.close();
    }
  }

  Future<CustomerLookupOutcome> getCustomerByUserId({
    required int userId,
    required String accessToken,
  }) async {
    final uri = _endpoint('/api/v1/customer/get-by-user-id', {
      'id_user': '$userId',
    });
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      });

    final client = _createClient();
    try {
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final bodyText = await streamed.stream.bytesToString();
      final status = streamed.statusCode;

      if (status == 200) {
        final decoded = jsonDecode(bodyText);
        if (decoded is Map<String, dynamic>) {
          return CustomerLookupOutcome.found(CustomerProfile.fromJson(decoded));
        }
        return const CustomerLookupOutcome.failure(
          CustomerLookupStatus.unavailable,
          httpStatus: 200,
        );
      }
      return CustomerLookupOutcome.failure(switch (status) {
        404 => CustomerLookupStatus.notFound,
        401 => CustomerLookupStatus.unauthorized,
        _ => CustomerLookupStatus.unavailable,
      }, httpStatus: status);
    } on TimeoutException {
      return const CustomerLookupOutcome.failure(
        CustomerLookupStatus.unavailable,
      );
    } on http.ClientException {
      return const CustomerLookupOutcome.failure(
        CustomerLookupStatus.unavailable,
      );
    } on FormatException {
      return const CustomerLookupOutcome.failure(
        CustomerLookupStatus.unavailable,
      );
    } finally {
      client.close();
    }
  }

  Future<CreateCustomerOutcome> createCustomer({
    required CreateCustomerPayload payload,
    String? accessToken,
  }) async {
    final uri = _endpoint('/api/v1/customer');
    final request = http.Request('POST', uri)
      ..followRedirects = false
      ..headers.addAll({
        if (localRoot != null && accessToken != null)
          'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
      })
      ..body = jsonEncode(payload.toJson());

    final client = _createClient();
    try {
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final bodyText = await streamed.stream.bytesToString();
      final status = streamed.statusCode;

      if (status == 201) {
        CustomerProfile? profile;
        if (bodyText.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(bodyText);
            if (decoded is Map<String, dynamic>) {
              profile = CustomerProfile.fromJson(decoded);
            }
          } on FormatException {
            profile = null;
          }
        }
        profile ??= CustomerProfile(
          id: 0,
          idUser: payload.idUser,
          kodeCustomer: '',
          namaLengkap: payload.namaLengkap,
          email: payload.email,
          noHp: payload.noHp,
          jenisKelamin: payload.jenisKelamin,
          bio: payload.bio,
          alamatDomisili: payload.alamatDomisili,
        );
        return CreateCustomerOutcome.created(profile);
      }
      if (status == 400) {
        return const CreateCustomerOutcome.failure(
          CreateCustomerStatus.invalidRequest,
          httpStatus: 400,
        );
      }
      if (status == 409) {
        return CreateCustomerOutcome.conflict(
          _detectConflictField(bodyText),
          httpStatus: 409,
        );
      }
      return CreateCustomerOutcome.failure(
        CreateCustomerStatus.unavailable,
        httpStatus: status,
      );
    } on TimeoutException {
      return const CreateCustomerOutcome.failure(
        CreateCustomerStatus.unavailable,
      );
    } on http.ClientException {
      return const CreateCustomerOutcome.failure(
        CreateCustomerStatus.unavailable,
      );
    } finally {
      client.close();
    }
  }

  Future<UpdateLocationOutcome> updateCustomerLocation({
    required UpdateCustomerLocationPayload payload,
    required String accessToken,
  }) async {
    final uri = _endpoint('/api/v1/customer/update-lat-long');
    final request = http.Request('PUT', uri)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer $accessToken',
      })
      ..body = jsonEncode(payload.toJson());

    final client = _createClient();
    try {
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final bodyText = await streamed.stream.bytesToString();
      final status = streamed.statusCode;

      if (status == 200) {
        CustomerProfile? profile;
        if (bodyText.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(bodyText);
            if (decoded is Map<String, dynamic>) {
              profile = CustomerProfile.fromJson(decoded);
            }
          } on FormatException {
            profile = null;
          }
        }
        return UpdateLocationOutcome.updated(profile);
      }

      return UpdateLocationOutcome.failure(switch (status) {
        400 => UpdateLocationStatus.invalidRequest,
        401 => UpdateLocationStatus.unauthorized,
        404 => UpdateLocationStatus.notFound,
        _ => UpdateLocationStatus.unavailable,
      }, httpStatus: status);
    } on TimeoutException {
      return const UpdateLocationOutcome.failure(
        UpdateLocationStatus.unavailable,
      );
    } on http.ClientException {
      return const UpdateLocationOutcome.failure(
        UpdateLocationStatus.unavailable,
      );
    } finally {
      client.close();
    }
  }

  Future<MitraListOutcome> fetchAvailableMitra({
    required String accessToken,
    int limit = 20,
    int offset = 0,
  }) async {
    final uri = _endpoint('/api/v1/mitra', {
      'Limit': '$limit',
      'Offset': '$offset',
    });
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      });

    final client = _createClient();
    try {
      final streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 15));
      final bodyText = await streamed.stream.bytesToString();
      final status = streamed.statusCode;

      if (status == 401) {
        return const MitraListOutcome.failure(
          MitraListStatus.unauthorized,
          httpStatus: 401,
        );
      }
      if (status != 200) {
        return MitraListOutcome.failure(
          MitraListStatus.unavailable,
          httpStatus: status,
        );
      }

      final decoded = jsonDecode(bodyText);
      final rawList = _extractList(decoded, const ['data', 'items', 'mitra']);
      final items = rawList
          .whereType<Map<String, dynamic>>()
          .map(MitraSummary.fromJson)
          .where((item) => item.namaLengkap.isNotEmpty)
          .toList();
      return MitraListOutcome.loaded(items);
    } on TimeoutException {
      return const MitraListOutcome.failure(MitraListStatus.unavailable);
    } on http.ClientException {
      return const MitraListOutcome.failure(MitraListStatus.unavailable);
    } on FormatException {
      return const MitraListOutcome.failure(MitraListStatus.unavailable);
    } finally {
      client.close();
    }
  }

  // List endpoints may return a bare JSON array or wrap rows under a key.
  List<dynamic> _extractList(Object? decoded, List<String> wrapperKeys) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      for (final key in wrapperKeys) {
        final value = decoded[key];
        if (value is List) return value;
      }
    }
    return const [];
  }

  CustomerConflictField _detectConflictField(String bodyText) {
    final lower = bodyText.toLowerCase();
    final hasEmail = lower.contains('email');
    final hasPhone =
        lower.contains('no_hp') ||
        lower.contains('no hp') ||
        lower.contains('hp') ||
        lower.contains('phone') ||
        lower.contains('telepon') ||
        lower.contains('ponsel');
    if (hasEmail && hasPhone) return CustomerConflictField.both;
    if (hasEmail) return CustomerConflictField.email;
    if (hasPhone) return CustomerConflictField.phone;
    return CustomerConflictField.unknown;
  }
}
