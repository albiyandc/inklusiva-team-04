import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pijat_netra/features/auth/auth_models.dart';
import 'package:pijat_netra/features/customer/customer_home_page.dart';
import 'package:pijat_netra/features/customer/customer_order_pages.dart';
import 'package:pijat_netra/features/demo_orders/demo_order_store.dart';
import 'package:pijat_netra/features/mitra/mitra_theme.dart';

void main() {
  for (final width in [320.0, 390.0, 768.0, 1440.0]) {
    testWidgets('Customer home reflows at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: mitraTheme(),
          home: CustomerHomePage(
            session: UserSession.demo(UserRole.pelanggan),
            onLogout: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pilih mitra pijat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('order review wraps a long address with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: mitraTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
        home: const CustomerOrderFlowPage(
          customer: DemoOrderStore.demoCustomer,
          mitra: DemoOrderStore.demoMitra,
          mitraName: 'Mitra Demo',
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('customer_order_schedule')),
      'Sabtu pukul 10.00',
    );
    await tester.enterText(
      find.byKey(const ValueKey('customer_order_address')),
      List.filled(12, 'Jalan panjang dengan patokan rumah').join(', '),
    );
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('customer_order_review_button')),
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.tap(
      find.byKey(const ValueKey('customer_order_review_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tinjau pesanan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
