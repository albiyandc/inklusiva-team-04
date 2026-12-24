import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DemoOrderStatus {
  waiting('Menunggu'),
  accepted('Diterima'),
  rejected('Ditolak'),
  completed('Selesai');

  const DemoOrderStatus(this.label);

  final String label;

  bool get isFinal => this == rejected || this == completed;
}

class DemoOrder {
  const DemoOrder({
    required this.id,
    required this.customer,
    required this.mitra,
    required this.mitraName,
    required this.schedule,
    required this.address,
    required this.status,
  });

  factory DemoOrder.fromJson(Map<String, dynamic> json) => DemoOrder(
    id: json['id'] as String,
    customer: json['customer'] as String,
    mitra: json['mitra'] as String,
    mitraName: json['mitraName'] as String,
    schedule: json['schedule'] as String,
    address: json['address'] as String,
    status: DemoOrderStatus.values.byName(json['status'] as String),
  );

  final String id;
  final String customer;
  final String mitra;
  final String mitraName;
  final String schedule;
  final String address;
  final DemoOrderStatus status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer': customer,
    'mitra': mitra,
    'mitraName': mitraName,
    'schedule': schedule,
    'address': address,
    'status': status.name,
  };

  DemoOrder withStatus(DemoOrderStatus status) => DemoOrder(
    id: id,
    customer: customer,
    mitra: mitra,
    mitraName: mitraName,
    schedule: schedule,
    address: address,
    status: status,
  );
}

class DemoOrderStore extends ChangeNotifier {
  DemoOrderStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static final shared = DemoOrderStore();
  static const demoCustomer = 'demo-customer';
  static const demoMitra = 'demo-mitra';
  static const _key = 'inklusiva.demo-orders.v1';

  final SharedPreferencesAsync _preferences;
  Future<void> _pending = Future.value();
  List<DemoOrder>? _orders;

  Future<void> load() => _serialize(() async {
    if (_orders != null) return;
    final raw = await _preferences.getString(_key);
    _orders = raw == null
        ? []
        : (jsonDecode(raw) as List)
              .map((item) => DemoOrder.fromJson(item as Map<String, dynamic>))
              .toList();
    notifyListeners();
  });

  List<DemoOrder> forCustomer(String customer) =>
      _orders?.where((order) => order.customer == customer).toList() ?? [];

  List<DemoOrder> forMitra(String mitra) =>
      _orders?.where((order) => order.mitra == mitra).toList() ?? [];

  Future<void> create({
    required String customer,
    required String mitra,
    required String mitraName,
    required String schedule,
    required String address,
  }) => _serialize(() async {
    final orders = _requireOrders();
    final id = 'DEMO-${DateTime.now().microsecondsSinceEpoch}';
    await _save([
      DemoOrder(
        id: id,
        customer: customer,
        mitra: mitra,
        mitraName: mitraName,
        schedule: schedule,
        address: address,
        status: DemoOrderStatus.waiting,
      ),
      ...orders,
    ]);
  });

  Future<void> transition(String id, String mitra, DemoOrderStatus status) =>
      _serialize(() async {
        final orders = _requireOrders();
        final index = orders.indexWhere(
          (order) => order.id == id && order.mitra == mitra,
        );
        if (index < 0) throw StateError('Pesanan tidak tersedia.');
        final current = orders[index];
        final allowed = switch (current.status) {
          DemoOrderStatus.waiting =>
            status == DemoOrderStatus.accepted ||
                status == DemoOrderStatus.rejected,
          DemoOrderStatus.accepted => status == DemoOrderStatus.completed,
          _ => false,
        };
        if (!allowed) throw StateError('Status pesanan sudah berubah.');
        await _save([...orders]..[index] = current.withStatus(status));
      });

  Future<void> resetMitra(String mitra) => _serialize(() async {
    await _save(
      _requireOrders().where((order) => order.mitra != mitra).toList(),
    );
  });

  List<DemoOrder> _requireOrders() =>
      _orders ?? (throw StateError('Pesanan belum dimuat.'));

  Future<void> _save(List<DemoOrder> orders) async {
    await _preferences.setString(
      _key,
      jsonEncode(orders.map((order) => order.toJson()).toList()),
    );
    _orders = orders;
    notifyListeners();
  }

  Future<void> _serialize(Future<void> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
