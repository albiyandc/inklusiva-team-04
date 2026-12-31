import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pijat_netra/features/auth/auth_models.dart';
import 'package:pijat_netra/features/customer/customer_home_page.dart';
import 'package:pijat_netra/features/customer/customer_order_pages.dart';
import 'package:pijat_netra/features/demo_orders/demo_order_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('customer home exposes its heading, booking, and navigation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerHomePage(
          session: UserSession.demo(UserRole.pelanggan),
          onLogout: () {},
        ),
      ),
    );

    expect(find.bySemanticsLabel('Pilih mitra pijat'), findsOneWidget);
    expect(find.bySemanticsLabel('Pilih & pesan'), findsOneWidget);
    final historyTab = tester.getSemantics(
      find.byKey(const ValueKey('customer_nav_history')),
    );
    final settingsTab = tester.getSemantics(
      find.byKey(const ValueKey('customer_nav_settings')),
    );
    expect(historyTab.label, contains('Riwayat'));
    expect(settingsTab.label, contains('Pengaturan'));
    semantics.dispose();
  });

  testWidgets('customer order status changes are exposed to semantics', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = DemoOrderStore();
    await store.load();
    await store.create(
      customer: DemoOrderStore.demoCustomer,
      mitra: DemoOrderStore.demoMitra,
      mitraName: 'Mitra Demo',
      schedule: 'Sabtu pukul 10.00',
      address: 'Jalan Contoh No. 10',
    );
    final order = store.forCustomer(DemoOrderStore.demoCustomer).single;
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerOrderDetailPage(
          customer: DemoOrderStore.demoCustomer,
          orderId: order.id,
          store: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final waitingStatus = tester.getSemantics(
      find.byKey(const ValueKey('customer_order_status')),
    );
    expect(waitingStatus.label, 'Mitra belum menanggapi pesananmu.');
    expect(waitingStatus.flagsCollection.isLiveRegion, isTrue);
    await store.transition(
      order.id,
      DemoOrderStore.demoMitra,
      DemoOrderStatus.accepted,
    );
    await tester.pumpAndSettle();

    final acceptedStatus = tester.getSemantics(
      find.byKey(const ValueKey('customer_order_status')),
    );
    expect(acceptedStatus.label, 'Mitra sudah menerima jadwalmu.');
    expect(acceptedStatus.flagsCollection.isLiveRegion, isTrue);
    expect(find.text('Mitra sudah menerima jadwalmu.'), findsOneWidget);
    semantics.dispose();
  });
}
