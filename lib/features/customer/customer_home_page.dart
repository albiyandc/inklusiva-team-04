import 'package:flutter/material.dart';

import '../auth/auth_models.dart';
import '../demo_orders/demo_order_store.dart';
import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import 'customer_api.dart';
import 'customer_location_page.dart';
import 'customer_models.dart';
import 'customer_order_pages.dart';
import 'customer_profile_edit_page.dart';
import 'customer_surface_page.dart';
import 'customer_local_location_page.dart';
import 'location_service.dart';

class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({
    super.key,
    required this.session,
    required this.onLogout,
    this.customerApi,
    this.locationService = const GeolocatorLocationService(),
    this.orderStore,
  });

  final UserSession session;
  final VoidCallback onLogout;
  final CustomerApi? customerApi;
  final LocationService locationService;
  final DemoOrderStore? orderStore;

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  int _tabIndex = 0;
  late CustomerProfile? _profile = widget.session.customerProfile;
  late String _demoAddress = _profile?.alamatDomisili ?? '';
  bool _loadingMitra = false;
  String? _mitraError;
  List<MitraSummary> _mitraList = const [];

  bool get _isDemo => widget.session.isDemo;
  DemoOrderStore get _store => widget.orderStore ?? DemoOrderStore.shared;
  String get _customerAccount => _isDemo
      ? DemoOrderStore.demoCustomer
      : 'pelanggan:${widget.session.email.trim().toLowerCase()}';

  @override
  void initState() {
    super.initState();
    if (!_isDemo && _profile != null) _loadMitra();
  }

  Future<void> _loadMitra() async {
    final api = widget.customerApi;
    final token = widget.session.accessToken;
    if (api == null || token == null || token.isEmpty) {
      setState(() {
        _loadingMitra = false;
        _mitraError = 'Koneksi daftar mitra belum tersedia. Coba lagi.';
      });
      return;
    }

    setState(() {
      _loadingMitra = true;
      _mitraError = null;
    });
    final outcome = await api.fetchAvailableMitra(accessToken: token);
    if (!mounted) return;
    setState(() {
      _loadingMitra = false;
      if (outcome.status == MitraListStatus.loaded) {
        _mitraList = outcome.items;
        _mitraError = null;
      } else if (outcome.status == MitraListStatus.unauthorized) {
        _mitraError = 'Sesi masuk berakhir. Silakan masuk kembali.';
      } else {
        _mitraError = 'Daftar mitra belum dapat dimuat saat ini.';
      }
    });
  }

  Future<void> _openLocation() async {
    final profile = _profile;
    final api = widget.customerApi;
    final token = widget.session.accessToken;
    if (!_isDemo &&
        profile != null &&
        api != null &&
        token != null &&
        token.isNotEmpty) {
      final updated = await Navigator.of(context).push<CustomerProfile>(
        MaterialPageRoute<CustomerProfile>(
          builder: (_) => Theme(
            data: mitraTheme(),
            child: CustomerLocationPage(
              profile: profile,
              accessToken: token,
              customerApi: api,
              locationService: widget.locationService,
            ),
          ),
        ),
      );
      if (!mounted || updated == null) return;
      setState(() {
        _profile = updated;
        _demoAddress = updated.alamatDomisili;
      });
      _notice('Lokasi layanan berhasil diperbarui.');
      return;
    }

    final address = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => CustomerLocalLocationPage(initialAddress: _demoAddress),
      ),
    );
    if (!mounted || address == null) return;
    setState(() {
      _demoAddress = address;
      if (_profile case final profile?) {
        _profile = profile.copyWith(alamatDomisili: address);
      }
    });
    _notice('Alamat layanan diperbarui di perangkat ini.');
  }

  Future<void> _editProfile() async {
    final current =
        _profile ??
        CustomerProfile(
          id: 0,
          idUser: widget.session.userId ?? 0,
          kodeCustomer: '',
          namaLengkap: widget.session.fullName,
          email: widget.session.email,
          noHp: widget.session.phone,
          jenisKelamin: '',
          alamatDomisili: _demoAddress,
        );
    final updated = await Navigator.of(context).push<CustomerProfile>(
      MaterialPageRoute<CustomerProfile>(
        builder: (_) =>
            CustomerProfileEditPage(profile: current, demo: _isDemo),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() {
      _profile = updated;
      _demoAddress = updated.alamatDomisili;
    });
    _notice(
      _isDemo
          ? 'Profil contoh diperbarui di perangkat ini.'
          : 'Perubahan profil hanya berlaku selama sesi ini. API belum menyediakan penyimpanan edit profil.',
    );
  }

  void _openOrder({required String mitra, required String name}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CustomerOrderFlowPage(
          customer: _customerAccount,
          mitra: mitra,
          mitraName: name,
          initialAddress: _profile?.alamatDomisili.isNotEmpty == true
              ? _profile!.alamatDomisili
              : _demoAddress,
          store: _store,
        ),
      ),
    );
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: mitraTheme(),
    child: Scaffold(
      backgroundColor: mitraSurface,
      appBar: AppBar(
        title: const Text(
          'INKLUSIVA',
          style: TextStyle(
            color: mitraTealDark,
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: .5,
          ),
        ),
        backgroundColor: mitraSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: switch (_tabIndex) {
                0 => _homeContent(context),
                1 => _historyContent(context),
                _ => _accountContent(context),
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            key: ValueKey('customer_nav_home'),
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            key: ValueKey('customer_nav_history'),
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            key: ValueKey('customer_nav_settings'),
            icon: Icon(Icons.account_circle_outlined),
            selectedIcon: Icon(Icons.account_circle_rounded),
            label: 'Pengaturan',
          ),
        ],
      ),
    ),
  );

  Widget _homeContent(BuildContext context) {
    final profile = _profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MitraTitle('Pilih mitra pijat'),
        const SizedBox(height: 4),
        Text(
          'Lihat informasi mitra sebelum memesan.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: mitraMuted),
        ),
        if (!_isDemo && profile != null) ...[
          const SizedBox(height: 18),
          CustomerPanel(
            color: mitraPanel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${profile.namaLengkap}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (profile.kodeCustomer.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Kode pelanggan: ${profile.kodeCustomer}'),
                ],
                const SizedBox(height: 12),
                CustomerSummaryRow(label: 'Nomor HP', value: profile.noHp),
                CustomerSummaryRow(
                  label: 'Alamat domisili',
                  value: profile.alamatDomisili.isNotEmpty
                      ? profile.alamatDomisili
                      : 'Belum diisi',
                ),
                if (profile.hasCoordinates)
                  CustomerSummaryRow(
                    label: 'Koordinat GPS',
                    value: '${profile.latitude}, ${profile.longitude}',
                  ),
                OutlinedButton.icon(
                  key: const ValueKey('set_location_button'),
                  onPressed: _openLocation,
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Perbarui lokasi'),
                ),
              ],
            ),
          ),
        ] else if (_isDemo) ...[
          const SizedBox(height: 18),
          const CustomerPanel(
            color: mitraPanel,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: mitraTealDark),
                SizedBox(width: 10),
                Expanded(child: Text('Mode demo · Data pesanan contoh')),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (_isDemo) _demoMitraCard(context) else _apiMitraList(context),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => setState(() => _tabIndex = 1),
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Riwayat pesanan'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => setState(() => _tabIndex = 2),
          icon: const Icon(Icons.settings_outlined),
          label: const Text('Pengaturan'),
        ),
      ],
    );
  }

  Widget _demoMitraCard(BuildContext context) => CustomerPanel(
    color: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mitra contoh', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Text('Mitra Demo', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        const Text('Pijat di alamat pelanggan'),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const ValueKey('customer_demo_book_button'),
            onPressed: () =>
                _openOrder(mitra: DemoOrderStore.demoMitra, name: 'Mitra Demo'),
            style: mitraPill(mitraTeal, Colors.white),
            child: const Text('Pesan'),
          ),
        ),
      ],
    ),
  );

  Widget _apiMitraList(BuildContext context) {
    if (_loadingMitra) {
      return CustomerPanel(
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Expanded(child: Text('Memuat daftar mitra…')),
            ],
          ),
        ),
      );
    }
    if (_mitraError case final error?) {
      return CustomerPanel(
        color: const Color(0xFFFFDAD6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: const TextStyle(color: Color(0xFF410002)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadMitra,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    if (_mitraList.isEmpty) {
      return CustomerPanel(
        color: mitraPanel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Belum ada mitra yang tersedia. Muat ulang untuk memeriksa kembali.',
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadMitra,
              child: const Text('Muat ulang'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final mitra in _mitraList)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CustomerPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mitra.namaLengkap,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text('Rating ${mitra.ratingRataRata.toStringAsFixed(1)}'),
                  Text(_formatTarif(mitra.tarifPerJam)),
                  if (mitra.bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(mitra.bio),
                  ],
                  const SizedBox(height: 12),
                  if (mitra.id > 0)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _openOrder(
                          mitra: 'mitra:${mitra.id}',
                          name: mitra.namaLengkap,
                        ),
                        style: mitraPill(mitraTeal, Colors.white),
                        child: const Text('Pesan'),
                      ),
                    )
                  else
                    const Text('Data ID mitra belum tersedia untuk pemesanan.'),
                ],
              ),
            ),
          ),
        OutlinedButton(onPressed: _loadMitra, child: const Text('Muat ulang')),
      ],
    );
  }

  Widget _historyContent(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const MitraTitle('Riwayat pesanan'),
      const SizedBox(height: 4),
      const Text('Lihat status pesanan yang dibuat dari akun ini.'),
      const SizedBox(height: 16),
      CustomerOrderHistoryView(
        key: ValueKey('customer_history_$_customerAccount'),
        customer: _customerAccount,
        store: _store,
        onChooseMitra: () => setState(() => _tabIndex = 0),
      ),
    ],
  );

  Widget _accountContent(BuildContext context) {
    final profile = _profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MitraTitle('Pengaturan'),
        const SizedBox(height: 4),
        Text(
          _isDemo ? 'Akun contoh' : 'Akun Pelanggan',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: mitraMuted),
        ),
        const SizedBox(height: 16),
        CustomerPanel(
          color: mitraPanel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile?.namaLengkap ?? widget.session.fullName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(profile?.email ?? widget.session.email),
              const SizedBox(height: 12),
              CustomerSummaryRow(
                label: 'Nomor HP',
                value: profile?.noHp.isNotEmpty == true
                    ? profile!.noHp
                    : widget.session.phone,
              ),
              CustomerSummaryRow(
                label: 'Alamat layanan',
                value: profile?.alamatDomisili.isNotEmpty == true
                    ? profile!.alamatDomisili
                    : (_demoAddress.isNotEmpty ? _demoAddress : 'Belum diatur'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('customer_edit_profile_button'),
          onPressed: _editProfile,
          style: _accountButtonStyle(),
          icon: const Icon(Icons.person_outline, color: mitraTeal),
          label: const Text('Edit profil'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const ValueKey('customer_update_location_button'),
          onPressed: _openLocation,
          style: _accountButtonStyle(),
          icon: const Icon(Icons.location_on_outlined, color: mitraTeal),
          label: const Text('Perbarui lokasi'),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('logout_button'),
          onPressed: widget.onLogout,
          style: _accountButtonStyle(
            background: const Color(0xFFFFDAD6),
            foreground: const Color(0xFF410002),
          ),
          child: const Text('Keluar'),
        ),
      ],
    );
  }

  ButtonStyle _accountButtonStyle({
    Color background = Colors.white,
    Color foreground = mitraInk,
  }) => mitraPill(background, foreground).copyWith(
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  String _formatTarif(double amount) {
    if (amount <= 0) return 'Tarif belum diatur';
    final value = amount.round().toString();
    final groups = <String>[];
    for (var end = value.length; end > 0; end -= 3) {
      final start = (end - 3).clamp(0, value.length);
      groups.insert(0, value.substring(start, end));
    }
    return 'Rp${groups.join('.')} / jam';
  }
}
