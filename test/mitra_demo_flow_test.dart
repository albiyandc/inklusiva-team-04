import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pijat_netra/features/demo_orders/demo_order_store.dart';
import 'package:pijat_netra/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  final storage = InMemorySharedPreferencesAsync.empty();
  SharedPreferencesAsyncPlatform.instance = storage;

  testWidgets(
    'same-device demo exposes both terminal statuses and resets orders',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp(apiBaseUrl: ''));
      await tap(tester, find.byKey(const ValueKey('demo_login_button')));
      final createdOrderIds = <String>[];

      for (final (schedule, address) in [
        ('Sabtu, pukul 10.00', 'Jalan Contoh No. 10'),
        ('Minggu, pukul 14.00', 'Jalan Contoh No. 11'),
      ]) {
        await tap(
          tester,
          find.byKey(const ValueKey('customer_demo_book_button')),
        );
        expect(find.text('Isi detail pesanan'), findsOneWidget);
        await tap(
          tester,
          find.byKey(const ValueKey('customer_order_review_button')),
        );
        expect(find.text('Isi jadwal.'), findsOneWidget);
        expect(find.text('Isi alamat layanan.'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('customer_order_schedule')),
          '   ',
        );
        await tester.enterText(
          find.byKey(const ValueKey('customer_order_address')),
          '   ',
        );
        await tap(
          tester,
          find.byKey(const ValueKey('customer_order_review_button')),
        );
        expect(find.text('Isi jadwal.'), findsOneWidget);
        expect(find.text('Isi alamat layanan.'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('customer_order_schedule')),
          schedule,
        );
        await tester.enterText(
          find.byKey(const ValueKey('customer_order_address')),
          address,
        );
        await tap(
          tester,
          find.byKey(const ValueKey('customer_order_review_button')),
        );
        expect(find.text(address), findsOneWidget);
        await tap(tester, find.text('Kembali'));
        expect(
          tester
              .widget<TextFormField>(
                find.byKey(const ValueKey('customer_order_schedule')),
              )
              .controller!
              .text,
          schedule,
        );
        expect(
          tester
              .widget<TextFormField>(
                find.byKey(const ValueKey('customer_order_address')),
              )
              .controller!
              .text,
          address,
        );
        await tap(
          tester,
          find.byKey(const ValueKey('customer_order_review_button')),
        );
        await tap(
          tester,
          find.byKey(const ValueKey('customer_order_send_button')),
        );
        expect(find.text('Pesanan terkirim'), findsOneWidget);
        expect(find.textContaining('Menunggu'), findsOneWidget);
        final savedOrder = DemoOrderStore.shared
            .forCustomer(DemoOrderStore.demoCustomer)
            .first;
        expect(savedOrder.schedule, schedule);
        expect(savedOrder.address, address);
        createdOrderIds.add(savedOrder.id);
        await tap(tester, find.text('Kembali'));
      }

      await tap(tester, find.byKey(const ValueKey('customer_nav_settings')));
      await tap(tester, find.byKey(const ValueKey('logout_button')));
      await tap(tester, find.byKey(const ValueKey('demo_mitra_login_button')));
      expect(find.text('Beranda Mitra'), findsOneWidget);
      await tap(tester, find.text('Buka pesanan masuk'));
      await tap(tester, find.text('Sabtu, pukul 10.00'));
      expect(find.text(createdOrderIds.first), findsOneWidget);
      expect(find.text('Jalan Contoh No. 10'), findsOneWidget);
      await tap(tester, find.text('Terima pesanan'));
      expect(find.text('Diterima'), findsOneWidget);
      await tap(tester, find.text('Tandai selesai'));
      expect(find.text('Selesai'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Minggu, pukul 14.00'));
      await tap(tester, find.text('Tolak pesanan'));
      expect(find.text('Ditolak'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining('Belum ada pesanan masuk'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Riwayat'));
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      expect(find.text('Pijat seluruh tubuh'), findsNWidgets(2));
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Ditolak'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Pengaturan'));
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      await tap(tester, find.byKey(const ValueKey('mitra_nav_home')));
      expect(find.text('Beranda Mitra'), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('mitra_nav_settings')));
      await tap(tester, find.text('Keluar'));
      await tap(tester, find.byKey(const ValueKey('demo_login_button')));
      await tap(tester, find.byKey(const ValueKey('customer_nav_history')));
      expect(find.textContaining(createdOrderIds.first), findsOneWidget);
      expect(find.textContaining(createdOrderIds.last), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Ditolak'), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('customer_nav_settings')));
      await tap(tester, find.byKey(const ValueKey('logout_button')));
      await tap(tester, find.byKey(const ValueKey('demo_mitra_login_button')));

      final reloaded = DemoOrderStore();
      await reloaded.load();
      expect(
        reloaded
            .forCustomer(DemoOrderStore.demoCustomer)
            .map((order) => order.status),
        [DemoOrderStatus.rejected, DemoOrderStatus.completed],
      );
      expect(reloaded.forCustomer('another-customer'), isEmpty);
      expect(reloaded.forMitra('another-mitra'), isEmpty);
      await expectLater(
        reloaded.transition(
          reloaded.forCustomer(DemoOrderStore.demoCustomer).first.id,
          'another-mitra',
          DemoOrderStatus.completed,
        ),
        throwsStateError,
      );

      await tap(tester, find.text('Pengaturan'));
      await tap(tester, find.text('Reset pesanan demo'));
      await tap(tester, find.text('Batal'));
      expect(
        DemoOrderStore.shared.forMitra(DemoOrderStore.demoMitra),
        hasLength(2),
      );
      await tap(tester, find.text('Reset pesanan demo'));
      await tap(tester, find.text('Reset pesanan'));
      expect(DemoOrderStore.shared.forMitra(DemoOrderStore.demoMitra), isEmpty);
      await tap(tester, find.text('Keluar'));
      expect(find.byKey(const ValueKey('demo_login_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      finder,
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
  }
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
