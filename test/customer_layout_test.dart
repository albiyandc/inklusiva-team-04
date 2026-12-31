import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:pijat_netra/features/auth/auth_models.dart';
import 'package:pijat_netra/features/customer/customer_home_page.dart';
import 'package:pijat_netra/features/customer/customer_models.dart';
import 'package:pijat_netra/features/customer/customer_order_pages.dart';
import 'package:pijat_netra/features/demo_orders/demo_order_store.dart';
import 'package:pijat_netra/features/mitra/mitra_theme.dart';

void main() {
  testWidgets('Settings uses Regular rows and Fill navigation at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: mitraTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: CustomerHomePage(
          session: UserSession.demo(UserRole.pelanggan),
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final destination = tester.widget<NavigationDestination>(
      find.byKey(const ValueKey('customer_nav_settings')),
    );
    expect((destination.icon as Icon).icon, PhosphorIconsRegular.gear);
    expect((destination.selectedIcon as Icon).icon, PhosphorIconsFill.gear);
    await tester.tap(find.byKey(const ValueKey('customer_nav_settings')));
    await tester.pumpAndSettle();
    expect(find.byIcon(PhosphorIconsRegular.caretRight), findsNWidgets(2));
    expect(
      tester.getSize(find.byKey(const ValueKey('logout_button'))).height,
      greaterThanOrEqualTo(44),
    );
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih mitra pijat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('bank details appear only after transfer is selected', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const account = 'BCA - 29183901348';
    await tester.pumpWidget(
      MaterialApp(
        theme: mitraTheme(),
        home: CustomerOrderFlowPage(
          customer: DemoOrderStore.demoCustomer,
          mitra: 'mitra:27',
          mitraName: 'Mitra Demo',
          loadMitraBankDetails: () async => const MitraBankDetails(
            bankName: 'BCA',
            accountNumber: '29183901348',
          ),
        ),
      ),
    );

    expect(find.text(account), findsNothing);
    final transferOption = find.widgetWithText(ChoiceChip, 'Transfer bank');
    await tester.tap(transferOption);
    await tester.pumpAndSettle();

    expect(find.text(account), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(account)).dy,
      greaterThan(tester.getBottomLeft(transferOption).dy),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tunai di tempat'));
    await tester.pumpAndSettle();
    expect(find.text(account), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transfer without bank details cannot proceed to review', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: mitraTheme(),
        home: const CustomerOrderFlowPage(
          customer: DemoOrderStore.demoCustomer,
          mitra: DemoOrderStore.demoMitra,
          mitraName: 'Mitra Demo',
        ),
      ),
    );

    final transferOption = find.widgetWithText(ChoiceChip, 'Transfer bank');
    await tester.tap(transferOption);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('belum tersedia pada koneksi ini'),
      findsOneWidget,
    );

    final reviewButton = find.byKey(
      const ValueKey('customer_order_review_button'),
    );
    await tester.ensureVisible(reviewButton);
    await tester.tap(reviewButton);
    await tester.pumpAndSettle();
    expect(find.text('Isi detail pesanan'), findsOneWidget);
    expect(
      find.text('Pastikan rincian pesanan sudah benar sebelum dikirim.'),
      findsNothing,
    );
  });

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

    expect(find.text('Tunai di tempat'), findsOneWidget);
    expect(find.text('Transfer bank'), findsOneWidget);
    expect(find.text('QRIS'), findsNothing);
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
