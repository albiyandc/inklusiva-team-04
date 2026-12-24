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

      for (final (schedule, address) in [
        ('Sabtu, pukul 10.00', 'Jalan Contoh No. 10'),
        ('Minggu, pukul 14.00', 'Jalan Contoh No. 11'),
      ]) {
        await tap(tester, find.text('Pesan ke Mitra contoh'));
        await tap(tester, find.text('Tinjau pesanan'));
        expect(find.text('Isi jadwal contoh.'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).first, schedule);
        await tester.enterText(find.byType(TextFormField).last, address);
        await tap(tester, find.text('Tinjau pesanan'));
        expect(find.text(address), findsOneWidget);
        await tap(tester, find.text('Kirim pesanan'));
        expect(find.text('Pijat seluruh tubuh · Menunggu'), findsWidgets);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      await tap(tester, find.byKey(const ValueKey('logout_button')));
      await tap(tester, find.byKey(const ValueKey('demo_mitra_login_button')));
      expect(find.text('Beranda Mitra'), findsOneWidget);
      await tap(tester, find.text('Buka pesanan masuk'));
      await tap(tester, find.text('Sabtu, pukul 10.00'));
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
      expect(find.text('Pijat seluruh tubuh · Selesai'), findsOneWidget);
      expect(find.text('Pijat seluruh tubuh · Ditolak'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Pengaturan'));
      await tap(tester, find.text('Keluar'));
      await tap(tester, find.byKey(const ValueKey('demo_login_button')));
      await tap(tester, find.text('Buka pesanan demo'));
      expect(find.text('Pijat seluruh tubuh · Selesai'), findsOneWidget);
      expect(find.text('Pijat seluruh tubuh · Ditolak'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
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
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
