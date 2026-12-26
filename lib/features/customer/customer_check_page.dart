import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app_theme.dart';
import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../auth/login_page.dart';
import '../home/home_shell_page.dart';
import '../partner_registration/signup_api.dart';
import 'complete_customer_profile_page.dart';
import 'customer_api.dart';

class CustomerCheckPage extends StatefulWidget {
  const CustomerCheckPage({
    super.key,
    required this.session,
    required this.customerApi,
    this.authApi,
    this.signupApi,
  });

  final UserSession session;
  final CustomerApi customerApi;
  final AuthApi? authApi;
  final SignupApi? signupApi;

  @override
  State<CustomerCheckPage> createState() => _CustomerCheckPageState();
}

class _CustomerCheckPageState extends State<CustomerCheckPage> {
  bool _loading = true;
  bool _sessionExpired = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkCustomerProfile();
  }

  Future<void> _checkCustomerProfile() async {
    setState(() {
      _loading = true;
      _sessionExpired = false;
      _errorMessage = null;
    });

    final token = widget.session.accessToken;
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _sessionExpired = true;
        _errorMessage = 'Sesi masuk tidak ditemukan. Silakan masuk kembali.';
      });
      return;
    }

    final userLookup = await widget.customerApi.findUserIdByEmail(
      email: widget.session.email,
      accessToken: token,
    );
    if (!mounted) return;

    if (userLookup.status == UserLookupStatus.unauthorized) {
      setState(() {
        _loading = false;
        _sessionExpired = true;
        _errorMessage =
            'Sesi Anda telah berakhir (HTTP 401). Silakan masuk kembali.';
      });
      return;
    }

    if (userLookup.status != UserLookupStatus.found ||
        userLookup.userId == null) {
      setState(() {
        _loading = false;
        _errorMessage = userLookup.status == UserLookupStatus.notFound
            ? 'Data akun pengguna untuk ${widget.session.email} tidak ditemukan di server.'
            : 'Gagal memeriksa data pengguna. Periksa koneksi internet lalu coba lagi.';
      });
      return;
    }

    final userId = userLookup.userId!;
    final customerLookup = await widget.customerApi.getCustomerByUserId(
      userId: userId,
      accessToken: token,
    );
    if (!mounted) return;

    if (customerLookup.status == CustomerLookupStatus.found &&
        customerLookup.profile != null) {
      final profile = customerLookup.profile!;
      final updatedSession = widget.session.copyWith(
        userId: userId,
        fullName: profile.namaLengkap.isNotEmpty
            ? profile.namaLengkap
            : widget.session.fullName,
        email: profile.email.isNotEmpty ? profile.email : widget.session.email,
        phone: profile.noHp.isNotEmpty ? profile.noHp : widget.session.phone,
        customerProfile: profile,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => HomeShellPage(
            session: updatedSession,
            authApi: widget.authApi,
            signupApi: widget.signupApi,
            customerApi: widget.customerApi,
          ),
        ),
      );
      return;
    }

    if (customerLookup.status == CustomerLookupStatus.notFound) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => CompleteCustomerProfilePage(
            session: widget.session.copyWith(userId: userId),
            userId: userId,
            customerApi: widget.customerApi,
            authApi: widget.authApi,
            signupApi: widget.signupApi,
          ),
        ),
      );
      return;
    }

    if (customerLookup.status == CustomerLookupStatus.unauthorized) {
      setState(() {
        _loading = false;
        _sessionExpired = true;
        _errorMessage =
            'Sesi Anda telah berakhir (HTTP 401). Silakan masuk kembali.';
      });
      return;
    }

    setState(() {
      _loading = false;
      _errorMessage =
          'Gagal memeriksa data pelanggan${customerLookup.httpStatus != null ? ' (HTTP ${customerLookup.httpStatus})' : ''}. Periksa koneksi lalu coba lagi.';
    });
  }

  void _backToLogin() {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _loading ? _buildLoading(context) : _buildError(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: BrandColors.green,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Memeriksa data pelanggan…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Menyiapkan beranda untuk ${widget.session.email}.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: BrandColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BrandColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              PhosphorIconsRegular.warningCircle,
              color: BrandColors.error,
              size: 28,
            ),
            const SizedBox(height: 12),
            Text(
              _sessionExpired
                  ? 'Sesi tidak aktif'
                  : 'Gagal memuat data pelanggan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Terjadi kendala saat memeriksa data pelanggan.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: BrandColors.muted),
            ),
            const SizedBox(height: 20),
            if (!_sessionExpired) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('customer_check_retry_button'),
                  onPressed: _checkCustomerProfile,
                  child: const Text('Coba lagi'),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: const ValueKey('customer_check_login_button'),
                onPressed: _backToLogin,
                child: const Text('Kembali ke masuk'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
