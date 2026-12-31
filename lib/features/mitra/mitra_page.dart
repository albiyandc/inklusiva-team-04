import 'package:flutter/material.dart';

import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../account_settings.dart';
import '../account_navigation.dart';
import 'motion/mitra_motion.dart';
import '../customer/customer_api.dart';
import '../customer/location_service.dart';
import '../demo_orders/demo_order_pages.dart';
import '../demo_orders/demo_order_store.dart';
import '../local_backend.dart';
import '../shared/service_catalog.dart';
import 'mitra_api.dart';
import 'mitra_profile_page.dart';
import 'mitra_surface_page.dart';
import 'mitra_theme.dart';

class MitraPage extends StatelessWidget {
  const MitraPage({
    super.key,
    required this.session,
    required this.onLogout,
    required this.locationService,
    this.api,
    this.authApi,
    this.customerApi,
  });

  final UserSession session;
  final VoidCallback onLogout;
  final LocationService locationService;
  final MitraApi? api;
  final AuthApi? authApi;
  final CustomerApi? customerApi;

  @override
  Widget build(BuildContext context) => Theme(
    data: mitraTheme(),
    child: _MitraHome(
      session: session,
      onLogout: onLogout,
      locationService: locationService,
      api: api,
      authApi: authApi,
      customerApi: customerApi,
    ),
  );
}

class _MitraHome extends StatefulWidget {
  const _MitraHome({
    required this.session,
    required this.onLogout,
    required this.locationService,
    this.api,
    this.authApi,
    this.customerApi,
  });

  final UserSession session;
  final VoidCallback onLogout;
  final LocationService locationService;
  final MitraApi? api;
  final AuthApi? authApi;
  final CustomerApi? customerApi;

  @override
  State<_MitraHome> createState() => _MitraHomeState();
}

class _MitraHomeState extends State<_MitraHome> {
  MitraProfile? _profile;
  int? _user;
  String? _error;
  bool _loading = true;
  bool _resetting = false;
  late UserSession _session = widget.session;
  late final _orders =
      LocalBackend.forSession(widget.customerApi, widget.session)?.orders ??
      DemoOrderStore.shared;

  bool get _local => widget.api == null || widget.session.isDemo;
  String get _account =>
      _local ? DemoOrderStore.demoMitra : 'mitra:${_profile?.id}';

  Future<String> _accessToken() async {
    final auth = widget.authApi;
    if (auth != null) {
      final updated = await auth.refreshMitraSession(_session);
      if (updated == null) throw const MitraApiException(401);
      if (!identical(updated, _session)) {
        _session = updated;
        await auth.rememberMitraSession(updated);
      }
    }
    final token = _session.accessToken;
    if (token == null || token.isEmpty) throw const MitraApiException(401);
    return token;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_local) {
      _loading = false;
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await _accessToken();
      final id =
          widget.session.userId ??
          (await widget.customerApi?.findUserIdByEmail(
            email: widget.session.email,
            accessToken: token,
          ))?.userId;
      if (id == null) throw const MitraApiException(0);
      final profile = await widget.api!.fetch(id, token);
      if (!mounted) return;
      setState(() {
        _user = id;
        _profile = profile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is MitraApiException
            ? error.message
            : 'Profil belum dapat dimuat. Coba lagi.';
        _loading = false;
      });
    }
  }

  Future<void> _editProfile({bool first = false}) async {
    final profile = await Navigator.of(context).push<MitraProfile>(
      MaterialPageRoute(
        builder: (_) => Theme(
          data: mitraTheme(),
          child: MitraProfilePage(
            session: widget.session,
            profile: _profile,
            first: first,
            onSave: (draft) async => _local
                ? draft
                : widget.api!.save(_user!, await _accessToken(), draft),
          ),
        ),
      ),
    );
    if (!mounted || profile == null) return;
    setState(() => _profile = profile);
    if (first) await _location(first: true);
  }

  Future<void> _location({bool first = false}) async {
    final updated = await Navigator.of(context).push<MitraProfile>(
      MaterialPageRoute(
        builder: (_) => Theme(
          data: mitraTheme(),
          child: MitraLocationPage(
            profile: _profile,
            local: _local,
            first: first,
            service: widget.locationService,
            onSave: (address, latitude, longitude) async {
              if (!_local) {
                return widget.api!.saveLocation(
                  _user!,
                  await _accessToken(),
                  address,
                  latitude,
                  longitude,
                );
              }
              final profile = _profile;
              return MitraProfile(
                id: profile?.id ?? 0,
                name: profile?.name ?? widget.session.fullName,
                email: profile?.email ?? widget.session.email,
                phone: profile?.phone ?? '',
                gender: profile?.gender ?? '',
                bio: profile?.bio ?? '',
                bankName: profile?.bankName ?? '',
                bankAccountNumber: profile?.bankAccountNumber ?? '',
                address: address,
              );
            },
          ),
        ),
      ),
    );
    if (mounted && updated != null) setState(() => _profile = updated);
  }

  Future<void> _reset(BuildContext settingsContext) async {
    if (_resetting) return;
    _resetting = true;
    try {
      final choice = await showDialog<bool>(
        context: settingsContext,
        builder: (context) => AlertDialog(
          title: const Text('Reset pesanan demo?'),
          content: const Text(
            'Pesanan contoh untuk akun Mitra ini akan dihapus dari perangkat.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset pesanan'),
            ),
          ],
        ),
      );
      if (choice != true || !mounted) return;
      final store = DemoOrderStore.shared;
      await store.load();
      await store.resetMitra(_account);
      if (settingsContext.mounted) {
        ScaffoldMessenger.of(settingsContext).showSnackBar(
          const SnackBar(content: Text('Pesanan demo sudah direset.')),
        );
      }
    } catch (_) {
      if (settingsContext.mounted) {
        ScaffoldMessenger.of(settingsContext).showSnackBar(
          const SnackBar(content: Text('Pesanan demo belum dapat direset.')),
        );
      }
    } finally {
      _resetting = false;
    }
  }

  int _tabIndex = 0;
  void _select(int index) => setState(() => _tabIndex = index);
  void _home() => _select(0);

  Widget _settings() => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: AccountSettings(
            role: _local ? 'Akun contoh · Mitra' : 'Akun Mitra',
            edit: _editProfile,
            location: _location,
            logout: widget.onLogout,
            reset: _local ? () => _reset(context) : null,
          ),
        ),
      ),
    ),
  );

  Widget _profileGate() => OrderScaffold(
    title: 'Beranda Mitra',
    kicker: 'Mitra',
    children: [
      if (_loading)
        Semantics(liveRegion: true, child: const Text('Memuat profil Mitra…'))
      else if (_error != null) ...[
        Semantics(liveRegion: true, child: Text(_error!)),
        const SizedBox(height: 12),
        FilledButton(onPressed: _load, child: const Text('Coba lagi')),
        TextButton(onPressed: widget.onLogout, child: const Text('Keluar')),
      ] else ...[
        const Text('Lengkapi profil agar dapat membuka beranda pesanan.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => _editProfile(first: true),
          child: const Text('Lengkapi profil'),
        ),
        TextButton(onPressed: widget.onLogout, child: const Text('Keluar')),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (_loading ||
        _error != null ||
        (!_local &&
            (profile == null ||
                profile.phone.isEmpty ||
                profile.gender.isEmpty ||
                profile.bankName.trim().isEmpty ||
                profile.bankAccountNumber.trim().isEmpty))) {
      return _profileGate();
    }
    return PopScope(
      canPop: _tabIndex == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _tabIndex != 0) _home();
      },
      child: Scaffold(
        appBar: _tabIndex == 2 ? SettingsHeader(onBack: _home) : null,
        body: SurfaceReveal(
          key: ValueKey(_tabIndex),
          child: switch (_tabIndex) {
            1 => DemoOrderList(
              account: _account,
              mitra: true,
              history: true,
              store: _orders,
              onBack: _home,
            ),
            2 => _settings(),
            _ => _MitraDashboard(
              key: ValueKey(_account),
              store: _orders,
              account: _account,
              name: profile?.name ?? widget.session.fullName,
              photoUrl: profile?.photoUrl ?? '',
              availability: profile?.availability ?? 'Tersedia',
              serviceCount: (profile?.services ?? defaultServiceOptions).length,
              verified:
                  profile?.verification == 'approved' ||
                  profile?.verification == 'verified',
              accountLabel: _local
                  ? 'Akun contoh'
                  : switch (profile?.verification) {
                      'pending' => 'Verifikasi: Menunggu',
                      'approved' || 'verified' => 'Verifikasi: Terverifikasi',
                      'rejected' => 'Verifikasi: Ditolak',
                      final String value when value.isNotEmpty =>
                        'Verifikasi: $value',
                      _ => 'Akun Mitra',
                    },
              showEmptyExample: _local,
            ),
          },
        ),
        bottomNavigationBar: AccountNavigation(
          role: 'mitra',
          selectedIndex: _tabIndex,
          onSelect: _select,
        ),
      ),
    );
  }
}

class _MitraDashboard extends StatefulWidget {
  const _MitraDashboard({
    required this.store,
    super.key,
    required this.account,
    required this.name,
    required this.accountLabel,
    required this.showEmptyExample,
    this.photoUrl = '',
    this.availability = 'Tersedia',
    this.serviceCount = 3,
    this.verified = false,
  });

  final String account;
  final DemoOrderStore store;
  final String name;
  final String accountLabel;
  final bool showEmptyExample;
  final String photoUrl;
  final String availability;
  final int serviceCount;
  final bool verified;

  @override
  State<_MitraDashboard> createState() => _MitraDashboardState();
}

class _MitraDashboardState extends State<_MitraDashboard> {
  DemoOrderStore get _store => widget.store;
  late Future<void> _loading = _store.load();

  void _openOrders() => openOrderPage(
    context,
    DemoOrderList(account: widget.account, mitra: true, store: _store),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MitraSurfacePage(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 34),
          const MitraTitle('Beranda Mitra'),
          const SizedBox(height: 4),
          Text(
            'Mitra',
            style: theme.textTheme.labelMedium?.copyWith(color: mitraTeal),
          ),
          const SizedBox(height: 6),
          Text(
            'Buka detail pesanan sebelum menanggapi.',
            style: theme.textTheme.bodyLarge?.copyWith(color: mitraMuted),
          ),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 86),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: mitraMint,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: mitraTeal.withValues(alpha: 0.25),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                MitraAvatar(
                  name: widget.name,
                  photoUrl: widget.photoUrl,
                  size: 52,
                  verified: widget.verified,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.accountLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: mitraTealDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(widget.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              widget.availability,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: mitraTealDark,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${widget.serviceCount} layanan aktif',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: mitraInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<void>(
            future: _loading,
            builder: (context, snapshot) => ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final incoming = _store
                    .forMitra(widget.account)
                    .where((order) => !order.status.isFinal);
                final String summary;
                if (snapshot.hasError) {
                  summary = 'Pesanan belum dapat dimuat';
                } else if (snapshot.connectionState != ConnectionState.done) {
                  summary = 'Memuat pesanan…';
                } else {
                  summary =
                      incoming.firstOrNull?.id ?? 'Belum ada pesanan masuk';
                }
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: mitraTealDark,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _store.isServer
                            ? 'Pesanan masuk'
                            : 'Pesanan masuk demo',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: snapshot.hasError,
                        child: Text(
                          summary,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: snapshot.hasError
                            ? () => setState(() => _loading = _store.load())
                            : _openOrders,
                        style: mitraPill(mitraMint, mitraTealDark, height: 47),
                        child: Text(
                          snapshot.hasError
                              ? 'Coba lagi'
                              : 'Buka pesanan masuk',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (widget.showEmptyExample) ...[
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () =>
                  openOrderPage(context, const DemoMitraEmptyPage()),
              style: mitraPill(mitraPanel, mitraMuted, height: 48),
              child: const Text('Lihat contoh tanpa pesanan masuk'),
            ),
          ],
        ],
      ),
      footer: const SizedBox.shrink(),
    );
  }
}
