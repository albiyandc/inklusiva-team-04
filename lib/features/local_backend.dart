import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth/auth_models.dart';
import 'customer/customer_api.dart';
import 'customer/customer_models.dart';
import 'demo_orders/demo_order_store.dart';

class LocalBackend {
  LocalBackend._(this.root, this.token);
  final Uri root;
  final String token;
  late final orders = _ServerOrders(this);

  static LocalBackend? forSession(CustomerApi? api, UserSession session) {
    final root = api?.localRoot;
    if (root == null || session.isDemo) return null;
    return LocalBackend._(root, session.accessToken ?? '');
  }

  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final client = http.Client();
    try {
      final req = http.Request(method, root.resolve(path))
        ..followRedirects = false
        ..headers['Authorization'] = 'Bearer $token';
      if (data != null) {
        req.headers['Content-Type'] = 'application/json; charset=utf-8';
        req.body = jsonEncode(data);
      }
      final response = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('Server lokal: ${response.statusCode}');
      }
      return response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } finally {
      client.close();
    }
  }

  Future<MitraBankDetails?> fetchMitraBankDetails(int mitraId) async {
    final response = await request('GET', 'mitra/$mitraId/payment-details');
    if (response is! Map<String, dynamic>) return null;
    final details = MitraBankDetails.fromJson(response);
    return details.bankName.isNotEmpty && details.accountNumber.isNotEmpty
        ? details
        : null;
  }

  Future<void> saveProfile(CustomerProfile p) async {
    await request('PUT', 'customer/${p.id}', {
      'nama_lengkap': p.namaLengkap,
      'email': p.email,
      'no_hp': p.noHp,
      'jenis_kelamin': p.jenisKelamin,
      'bio': p.bio,
      'alamat_domisili': p.alamatDomisili,
    });
  }
}

class _ServerOrders extends DemoOrderStore {
  _ServerOrders(this.backend);
  final LocalBackend backend;
  List<DemoOrder> items = [];
  int generation = 0;
  @override
  bool get isServer => true;
  @override
  Future<void> load() async {
    final current = ++generation;
    final data = await backend.request('GET', 'orders') as List;
    if (current != generation) return;
    items = data.map((o) => DemoOrder.fromJson(o)).toList();
    notifyListeners();
  }

  @override
  List<DemoOrder> forCustomer(String customer) =>
      items.where((o) => o.customer == customer).toList();
  @override
  List<DemoOrder> forMitra(String mitra) =>
      items.where((o) => o.mitra == mitra).toList();
  @override
  Future<void> create({
    required String customer,
    required String mitra,
    required String mitraName,
    required String schedule,
    required String address,
    String serviceName = 'Pijat seluruh tubuh',
    int durationMinutes = 60,
    int price = 75000,
    String paymentMethod = 'Tunai di tempat',
    String notes = '',
    String latitude = '',
    String longitude = '',
  }) async {
    final data = await backend.request('POST', 'orders', {
      'mitraId': int.parse(mitra.split(':').last),
      'schedule': schedule,
      'address': address,
      'serviceName': serviceName,
      'durationMinutes': durationMinutes,
      'price': price,
      'paymentMethod': paymentMethod,
      'notes': notes,
      'latitude': latitude,
      'longitude': longitude,
    });
    generation++;
    items = [
      DemoOrder(
        id: data['id'],
        customer: customer,
        mitra: mitra,
        mitraName: mitraName,
        schedule: schedule,
        address: address,
        status: DemoOrderStatus.waiting,
        serviceName: serviceName,
        durationMinutes: durationMinutes,
        price: price,
        paymentMethod: paymentMethod,
        paymentStatus: 'Belum bayar',
        notes: notes,
        latitude: latitude,
        longitude: longitude,
      ),
      ...items,
    ];
    notifyListeners();
  }

  @override
  Future<void> markPaid(String id, String mitra) async {
    await backend.request('PATCH', 'orders/${Uri.encodeComponent(id)}', {
      'paymentStatus': 'Lunas',
    });
    generation++;
    items = [
      for (final o in items)
        if (o.id == id) o.withPaymentStatus('Lunas') else o,
    ];
    notifyListeners();
  }

  @override
  Future<void> transition(
    String id,
    String mitra,
    DemoOrderStatus status,
  ) async {
    await backend.request('PATCH', 'orders/${Uri.encodeComponent(id)}', {
      'status': status.name,
    });
    generation++;
    items = [
      for (final o in items)
        if (o.id == id) o.withStatus(status) else o,
    ];
    notifyListeners();
  }
}
