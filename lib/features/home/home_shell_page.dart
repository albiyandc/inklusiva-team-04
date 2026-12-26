import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app_theme.dart';
import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../auth/login_page.dart';
import '../customer/customer_api.dart';
import '../customer/customer_home_page.dart';
import '../customer/customer_location_page.dart';
import '../customer/customer_models.dart';
import '../customer/location_service.dart';
import '../demo_orders/demo_order_pages.dart';
import '../demo_orders/demo_order_store.dart';
import '../mitra/mitra_page.dart';
import '../local_backend.dart';
import '../mitra/motion/mitra_motion.dart';
import '../partner_registration/signup_api.dart';

class HomeShellPage extends StatefulWidget {
  const HomeShellPage({
    super.key,
    required this.session,
    this.authApi,
    this.signupApi,
    this.customerApi,
    this.locationService = const GeolocatorLocationService(),
  });

  final UserSession session;
  final AuthApi? authApi;
  final SignupApi? signupApi;
  final CustomerApi? customerApi;
  final LocationService locationService;

  @override
  State<HomeShellPage> createState() => _HomeShellPageState();
}

class _HomeShellPageState extends State<HomeShellPage> {
  int _tabIndex = 0;
  bool _loadingMitra = false;
  String? _mitraError;
  List<MitraSummary> _mitraList = const [];
  CustomerProfile? _customerProfile;

  String get _demoCustomer => widget.session.isDemo
      ? DemoOrderStore.demoCustomer
      : 'pelanggan:${widget.session.email.trim().toLowerCase()}';

  @override
  void initState() {
    super.initState();
    _customerProfile = widget.session.customerProfile;
    if (widget.session.role == UserRole.pelanggan &&
        _customerProfile != null &&
        widget.customerApi != null &&
        (widget.session.accessToken?.isNotEmpty ?? false)) {
      _loadMitra();
    }
  }

  Future<void> _openCustomerLocation() async {
    final profile = _customerProfile;
    final api = widget.customerApi;
    final token = widget.session.accessToken;
    if (profile == null || api == null || token == null || token.isEmpty) {
      _showPrototypeNotice(
        'Masuk dengan akun pelanggan terhubung API untuk menyimpan lokasi.',
      );
      return;
    }

    final updated = await Navigator.of(context).push<CustomerProfile>(
      MaterialPageRoute<CustomerProfile>(
        builder: (_) => CustomerLocationPage(
          profile: profile,
          accessToken: token,
          customerApi: api,
          locationService: widget.locationService,
        ),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _customerProfile = updated);
    _showPrototypeNotice('Lokasi layanan berhasil diperbarui.');
  }

  Future<void> _loadMitra() async {
    final api = widget.customerApi;
    final token = widget.session.accessToken;
    if (api == null || token == null || token.isEmpty) return;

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
      } else if (outcome.status == MitraListStatus.unauthorized) {
        _mitraError = 'Sesi masuk berakhir (HTTP 401). Silakan masuk kembali.';
      } else {
        _mitraError = 'Daftar mitra belum dapat dimuat saat ini.';
      }
    });
  }

  Future<void> _logout() async {
    final local = LocalBackend.forSession(widget.customerApi, widget.session);
    if (local != null) {
      try {
        await local.request('POST', 'logout');
      } catch (_) {
        if (mounted) {
          _showPrototypeNotice(
            'Server lokal tidak dapat dihubungi. Sesi di perangkat ditutup.',
          );
        }
      }
    }
    if (widget.session.role == UserRole.terapis &&
        !widget.session.isDemo &&
        (widget.session.refreshToken?.isNotEmpty ?? false)) {
      try {
        await widget.authApi?.forgetMitraSession();
      } catch (_) {
        if (mounted) {
          _showPrototypeNotice('Sesi belum dapat dihapus. Coba keluar lagi.');
        }
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          authApi: widget.authApi,
          signupApi: widget.signupApi,
          customerApi: widget.customerApi,
        ),
      ),
      (_) => false,
    );
  }

  void _showPrototypeNotice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: BrandColors.greenDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.session.role) {
      UserRole.pelanggan =>
        !widget.session.isDemo && widget.session.customerProfile == null
            ? _buildPelangganShell(context)
            : CustomerHomePage(
                session: widget.session,
                onLogout: _logout,
                customerApi: widget.customerApi,
                locationService: widget.locationService,
              ),
      UserRole.terapis => MitraPage(
        session: widget.session,
        onLogout: _logout,
        locationService: widget.locationService,
        api: widget.authApi?.mitraApi,
        authApi: widget.authApi,
        customerApi: widget.customerApi,
      ),
      UserRole.pengelola => _buildPengelolaShell(context),
    };
  }

  // ---------------------------------------------------------------------------
  // PELANGGAN SHELL (Mockup C01, X01, C08)
  // ---------------------------------------------------------------------------

  Widget _buildPelangganShell(BuildContext context) {
    const titles = ['Beranda', 'Pesanan saya', 'Akun'];
    final canLogout = _customerProfile != null || widget.session.isDemo;
    return Scaffold(
      appBar: _buildHeader(
        context,
        title: titles[_tabIndex],
        subtitle: widget.session.contextBadge,
        showLogout: canLogout,
      ),
      body: SurfaceReveal(
        key: ValueKey(_tabIndex),
        child: _centeredBody(context, switch (_tabIndex) {
          0 => _pelangganBeranda(context),
          1 => _pelangganPesanan(context),
          _ => _pelangganAkun(context),
        }),
      ),
      bottomNavigationBar: _bottomNav(
        selectedIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        items: const [
          _NavItem(
            PhosphorIconsRegular.house,
            PhosphorIconsFill.house,
            'Beranda',
          ),
          _NavItem(
            PhosphorIconsRegular.calendarBlank,
            PhosphorIconsFill.calendarBlank,
            'Pesanan',
          ),
          _NavItem(
            PhosphorIconsRegular.userCircle,
            PhosphorIconsFill.userCircle,
            'Akun',
          ),
        ],
      ),
    );
  }

  Widget _pelangganBeranda(BuildContext context) {
    if (widget.session.isDemo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pilih mitra pijat',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          demoNotice,
          FilledButton(
            onPressed: () => openOrderPage(
              context,
              DemoOrderForm(
                customer: _demoCustomer,
                mitra: DemoOrderStore.demoMitra,
                mitraName: 'Mitra contoh',
              ),
            ),
            child: const Text('Pesan ke Mitra contoh'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () =>
                openOrderPage(context, DemoOrderList(account: _demoCustomer)),
            child: const Text('Buka pesanan demo'),
          ),
        ],
      );
    }
    final profile = _customerProfile;
    if (profile != null) {
      return _pelangganLiveBeranda(context, profile);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _apiStatusBanner(context),
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'Waktu untuk\n'),
              TextSpan(
                text: 'merawat diri.',
                style: TextStyle(color: BrandColors.gold),
              ),
            ],
          ),
          style: _headlineStyle(context),
        ),
        const SizedBox(height: 8),
        Text(
          'Pilih layanan pijat sesuai kebutuhanmu.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 20),
        _surfaceCard(
          onTap: () => _showPrototypeNotice(
            'Lokasi layanan menggunakan Alamat contoh pelanggan.',
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi layanan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Alamat contoh pelanggan',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: BrandColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: BrandColors.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  PhosphorIconsRegular.mapPin,
                  color: BrandColors.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _assuranceBanner('Pendampingan oleh unit organisasi.'),
        const SizedBox(height: 16),
        for (final service in const [
          (
            'Relaksasi tubuh',
            'Pilihan durasi 60 atau 90 menit',
            PhosphorIconsRegular.flowerLotus,
          ),
          (
            'Pijat refleksi',
            'Pilihan durasi 60 atau 90 menit',
            PhosphorIconsRegular.handHeart,
          ),
          (
            'Pijat punggung',
            'Pilihan durasi 60 atau 90 menit',
            PhosphorIconsRegular.personArmsSpread,
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _surfaceCard(
              onTap: () => _showPrototypeNotice(
                'Layanan "${service.$1}" dipilih. Lanjutkan ke alur pemesanan di tahap berikutnya.',
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: BrandColors.paleGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(service.$3, color: BrandColors.green),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.$1,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          service.$2,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: BrandColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    PhosphorIconsRegular.caretRight,
                    color: BrandColors.muted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _pelangganLiveBeranda(BuildContext context, CustomerProfile profile) {
    final code = profile.kodeCustomer.isNotEmpty
        ? profile.kodeCustomer
        : 'Pelanggan';
    final address = profile.alamatDomisili.isNotEmpty
        ? profile.alamatDomisili
        : 'Belum diisi';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _apiStatusBanner(context),
        Semantics(
          header: true,
          child: Text(
            'Halo, ${profile.namaLengkap}',
            style: _headlineStyle(context),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Kode pelanggan: $code',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: BrandColors.green,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        Text('Ringkasan profil', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        _surfaceCard(
          child: Column(
            children: [
              _keyValueRow('Nomor HP', profile.noHp),
              const Divider(height: 20),
              _keyValueRow('Alamat domisili', address),
              const Divider(height: 20),
              _keyValueRow(
                'Pesanan selesai',
                '${profile.totalPesananSelesai} pesanan',
              ),
              const Divider(height: 20),
              _keyValueRow(
                'Koordinat GPS',
                profile.hasCoordinates
                    ? '${profile.latitude}, ${profile.longitude}'
                    : 'Belum diatur',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('set_location_button'),
            onPressed: _openCustomerLocation,
            icon: const Icon(PhosphorIconsRegular.mapPin, size: 20),
            label: const Text('Atur Lokasi Saya'),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Mitra tersedia',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (!_loadingMitra && widget.customerApi != null)
              TextButton(
                onPressed: _loadMitra,
                child: const Text('Muat ulang'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_loadingMitra)
          _surfaceCard(
            child: const Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: BrandColors.green,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(child: Text('Memuat daftar mitra tersedia…')),
              ],
            ),
          )
        else if (_mitraError case final error?)
          _surfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.warningCircle,
                      color: BrandColors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error,
                        style: const TextStyle(color: BrandColors.error),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _loadMitra,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          )
        else if (_mitraList.isEmpty)
          _surfaceCard(
            child: const Text(
              'Belum ada mitra yang tersedia saat ini. Muat ulang untuk memeriksa kembali.',
              style: TextStyle(color: BrandColors.muted),
            ),
          )
        else
          for (final mitra in _mitraList)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _surfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: BrandColors.paleGreen,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            PhosphorIconsRegular.user,
                            color: BrandColors.green,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mitra.namaLengkap,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Rating ${mitra.ratingRataRata.toStringAsFixed(1)} · ${_formatTarif(mitra.tarifPerJam)}',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: BrandColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (mitra.bio.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        mitra.bio,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: BrandColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => openOrderPage(
                        context,
                        DemoOrderForm(
                          customer: _demoCustomer,
                          mitra: 'mitra:${mitra.id}',
                          mitraName: mitra.namaLengkap,
                        ),
                      ),
                      child: const Text('Buat pesanan demo'),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  String _formatTarif(double amount) {
    if (amount <= 0) return 'Tarif belum diatur';
    final rounded = amount.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < rounded.length; i++) {
      final remaining = rounded.length - i;
      buffer.write(rounded[i]);
      if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
    }
    return 'Rp$buffer / jam';
  }

  Widget _pelangganPesanan(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        demoNotice,
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () =>
                openOrderPage(context, DemoOrderList(account: _demoCustomer)),
            child: const Text('Buka pesanan demo'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => setState(() => _tabIndex = 0),
            child: const Text('Pilih layanan'),
          ),
        ),
      ],
    );
  }

  Widget _pelangganAkun(BuildContext context) {
    final profile = _customerProfile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Informasi akun', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        _surfaceCard(
          child: Column(
            children: [
              if (profile != null && profile.kodeCustomer.isNotEmpty) ...[
                _keyValueRow('Kode pelanggan', profile.kodeCustomer),
                const Divider(height: 20),
              ],
              _keyValueRow(
                'Nama',
                profile?.namaLengkap ?? widget.session.fullName,
              ),
              const Divider(height: 20),
              _keyValueRow('Email', profile?.email ?? widget.session.email),
              const Divider(height: 20),
              _keyValueRow(
                'Nomor ponsel',
                profile?.noHp ?? widget.session.phone,
              ),
              if (profile != null) ...[
                const Divider(height: 20),
                _keyValueRow('Jenis kelamin', profile.genderLabel),
                const Divider(height: 20),
                _keyValueRow(
                  'Alamat domisili',
                  profile.alamatDomisili.isNotEmpty
                      ? profile.alamatDomisili
                      : 'Belum diisi',
                ),
                const Divider(height: 20),
                _keyValueRow(
                  'Koordinat GPS',
                  profile.hasCoordinates
                      ? '${profile.latitude}, ${profile.longitude}'
                      : 'Belum diatur',
                ),
                if (profile.bio.isNotEmpty) ...[
                  const Divider(height: 20),
                  _keyValueRow('Bio', profile.bio),
                ],
                const Divider(height: 20),
                _keyValueRow(
                  'Pesanan selesai',
                  '${profile.totalPesananSelesai} pesanan',
                ),
              ],
            ],
          ),
        ),
        if (widget.session.apiProof case final proof?) ...[
          const SizedBox(height: 16),
          Text(
            'Bukti koneksi API',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          _apiProofDetailsCard(proof),
        ],
        const SizedBox(height: 16),
        _surfaceCard(
          onTap: profile != null
              ? _openCustomerLocation
              : () => _showPrototypeNotice(
                  'Alamat tersimpan: Alamat contoh pelanggan.',
                ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile != null ? 'Atur Lokasi Saya' : 'Alamat layanan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      profile != null
                          ? 'Perbarui koordinat GPS dan alamat layanan'
                          : 'Kelola alamat tersimpan',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: BrandColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(PhosphorIconsRegular.mapPin, color: BrandColors.green),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _surfaceCard(
          onTap: () =>
              _showPrototypeNotice('Hubungi unit pengelola (simulasi).'),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bantuan pemesanan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Hubungi unit pengelola',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: BrandColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                PhosphorIconsRegular.headset,
                color: BrandColors.green,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            key: const ValueKey('logout_button'),
            onPressed: _logout,
            child: const Text('Keluar akun'),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PENGELOLA SHELL (Mockup A01–A04)
  // ---------------------------------------------------------------------------

  Widget _buildPengelolaShell(BuildContext context) {
    const titles = [
      'Pesanan unit',
      'Atur penugasan',
      'Verifikasi terapis',
      'Keuangan layanan',
    ];
    return Scaffold(
      appBar: _buildHeader(
        context,
        title: titles[_tabIndex],
        subtitle: widget.session.contextBadge,
        showLogout: true,
      ),
      body: _centeredBody(context, switch (_tabIndex) {
        0 => _pengelolaPesanan(context),
        1 => _pengelolaPenugasan(context),
        2 => _pengelolaVerifikasi(context),
        _ => _pengelolaKeuangan(context),
      }),
      bottomNavigationBar: _bottomNav(
        selectedIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        items: const [
          _NavItem(
            PhosphorIconsRegular.listChecks,
            PhosphorIconsFill.listChecks,
            'Pesanan',
          ),
          _NavItem(
            PhosphorIconsRegular.car,
            PhosphorIconsFill.car,
            'Penugasan',
          ),
          _NavItem(
            PhosphorIconsRegular.shieldCheck,
            PhosphorIconsFill.shieldCheck,
            'Verifikasi',
          ),
          _NavItem(
            PhosphorIconsRegular.wallet,
            PhosphorIconsFill.wallet,
            'Keuangan',
          ),
        ],
      ),
    );
  }

  Widget _pengelolaPesanan(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _apiStatusBanner(context),
        Text('Operasional hari ini.', style: _headlineStyle(context)),
        const SizedBox(height: 12),
        _keyValueRow('Pesanan aktif', '1 pesanan'),
        const SizedBox(height: 14),
        _surfaceCard(
          onTap: () => setState(() => _tabIndex = 1),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Terapis tersedia',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '1 terapis',
                      style: TextStyle(color: BrandColors.muted),
                    ),
                  ],
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight, color: BrandColors.muted),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _surfaceCard(
          onTap: () => setState(() => _tabIndex = 3),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transaksi aktif',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Pembayaran belum dikonfirmasi',
                      style: TextStyle(color: BrandColors.muted),
                    ),
                  ],
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight, color: BrandColors.muted),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'PSN-001 / contoh',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: BrandColors.goldSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Menunggu konfirmasi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: BrandColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                '10 Okt 2026, 14.00',
                style: TextStyle(color: BrandColors.muted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() => _tabIndex = 1),
                  child: const Text('Lihat pesanan'),
                ),
              ),
            ],
          ),
        ),
        if (widget.session.apiProof case final proof?) ...[
          const SizedBox(height: 14),
          _apiProofDetailsCard(proof),
        ],
      ],
    );
  }

  Widget _pengelolaPenugasan(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PSN-001 / contoh',
          style: TextStyle(color: BrandColors.muted),
        ),
        const SizedBox(height: 10),
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Relaksasi tubuh',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const Text(
                '10 Okt 2026, 14.00',
                style: TextStyle(color: BrandColors.muted),
              ),
              const Divider(height: 20),
              _keyValueRow('Durasi', '60 menit'),
              const SizedBox(height: 6),
              _keyValueRow('Terapis', 'Belum ditugaskan'),
              const SizedBox(height: 6),
              _keyValueRow('Pendamping', 'Belum ditugaskan'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pengelolaVerifikasi(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Terapis A / contoh',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BrandColors.goldSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            children: [
              Icon(
                PhosphorIconsRegular.clock,
                color: BrandColors.ink,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Perlu diperiksa',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: BrandColors.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _assuranceBanner(
          'Periksa lampiran dan kompetensi sebelum menyetujui terapis.',
        ),
      ],
    );
  }

  Widget _pengelolaKeuangan(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _surfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PSN-001 / contoh',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 12),
              _keyValueRow('Tarif layanan', 'Rp120.000'),
              const SizedBox(height: 6),
              _keyValueRow('Mobilisasi', 'Rp20.000'),
              const Divider(height: 20),
              _keyValueRow('Total', 'Rp140.000'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Pembagian layanan',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        _surfaceCard(
          child: Column(
            children: [
              _keyValueRow('Bagian terapis', 'Rp96.000'),
              const Divider(height: 20),
              _keyValueRow('Bagian unit', 'Rp24.000'),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED UI HELPERS
  // ---------------------------------------------------------------------------

  Widget _apiStatusBanner(BuildContext context) {
    final proof = widget.session.apiProof;
    if (proof == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          key: const ValueKey('demo_status_banner'),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BrandColors.goldSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BrandColors.gold),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                PhosphorIconsRegular.info,
                color: BrandColors.ink,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mode prototipe: masuk sebagai ${widget.session.fullName} menggunakan data contoh.',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: BrandColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Semantics(
        liveRegion: true,
        child: Container(
          key: const ValueKey('api_login_proof_banner'),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BrandColors.paleGreen,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BrandColors.green.withValues(alpha: .35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                PhosphorIconsRegular.sealCheck,
                color: BrandColors.green,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Berhasil login (HTTP ${proof.statusCode})',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: BrandColors.green,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'API ${proof.endpoint} terkirim untuk ${widget.session.email}. Peran: ${proof.serverRole}. ${proof.hasAccessToken ? 'Token JWT aktif.' : 'Sesi aktif.'}',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: BrandColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _apiProofDetailsCard(ApiAuthProof proof) {
    return _surfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _keyValueRow('Endpoint', proof.endpoint),
          const Divider(height: 18),
          _keyValueRow('Status respon', 'HTTP ${proof.statusCode} OK'),
          const Divider(height: 18),
          _keyValueRow('Peran server', proof.serverRole),
          const Divider(height: 18),
          _keyValueRow(
            'Access token',
            proof.hasAccessToken ? 'Diterima' : 'Tidak ada',
          ),
          const Divider(height: 18),
          _keyValueRow(
            'Refresh token',
            proof.hasRefreshToken ? 'Diterima' : 'Tidak ada',
          ),
        ],
      ),
    );
  }

  TextStyle? _headlineStyle(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 420;
    return compact
        ? Theme.of(context).textTheme.headlineSmall
        : Theme.of(context).textTheme.headlineMedium;
  }

  PreferredSizeWidget _buildHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
    bool showLogout = false,
  }) {
    return AppBar(
      backgroundColor: BrandColors.cream,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 72,
      automaticallyImplyLeading: false,
      leading: _tabIndex > 0
          ? IconButton(
              key: const ValueKey('home_tab_back_button'),
              tooltip: 'Kembali ke beranda',
              onPressed: () => setState(() => _tabIndex = 0),
              icon: const Icon(PhosphorIconsRegular.arrowLeft, size: 20),
            )
          : null,
      shape: const Border(bottom: BorderSide(color: BrandColors.border)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          Text(
            subtitle,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: BrandColors.muted),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: showLogout
              ? TextButton.icon(
                  key: const ValueKey('logout_button'),
                  onPressed: _logout,
                  icon: const Icon(PhosphorIconsRegular.signOut, size: 18),
                  label: const Text('Keluar'),
                )
              : const Text(
                  appName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: BrandColors.green,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _centeredBody(BuildContext context, Widget child) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 420;
    final tablet = width >= 600;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 24,
        vertical: compact ? 20 : 28,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tablet ? 600 : 560),
          child: child,
        ),
      ),
    );
  }

  Widget _bottomNav({
    required int selectedIndex,
    required ValueChanged<int> onTap,
    required List<_NavItem> items,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: BrandColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onTap,
        backgroundColor: Colors.white,
        indicatorColor: BrandColors.paleGreen,
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon, color: BrandColors.muted),
              selectedIcon: Icon(item.selectedIcon, color: BrandColors.green),
              label: item.label,
            ),
        ],
      ),
    );
  }

  Widget _assuranceBanner(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BrandColors.paleGreen,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: BrandColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            PhosphorIconsRegular.shieldCheck,
            color: BrandColors.green,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: BrandColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _surfaceCard({required Widget child, VoidCallback? onTap}) {
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BrandColors.border),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: card,
    );
  }

  Widget _keyValueRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: BrandColors.muted)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: BrandColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem {
  const _NavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
