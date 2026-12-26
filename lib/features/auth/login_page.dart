import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../customer/customer_api.dart';
import '../customer/customer_check_page.dart';
import '../customer/customer_registration_page.dart';
import '../home/home_shell_page.dart';
import '../partner_registration/partner_registration_page.dart';
import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import '../partner_registration/signup_api.dart';
import '../partner_registration/signup_progress.dart';
import 'auth_api.dart';
import 'auth_models.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.authApi,
    this.signupApi,
    this.customerApi,
    this.initialEmail,
    this.initialRole,
    this.signupConfirmed = false,
    this.restoreSession = false,
  });

  final AuthApi? authApi;
  final SignupApi? signupApi;
  final CustomerApi? customerApi;
  final String? initialEmail;
  final UserRole? initialRole;
  final bool signupConfirmed;
  final bool restoreSession;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final TextEditingController _email;
  final _password = TextEditingController();

  UserRole _selectedRole = UserRole.pelanggan;
  bool _hidePassword = true;
  bool _hasValidated = false;
  bool _submitting = false;
  bool _manualEntry = false;
  String? _errorMessage;
  _AccessScreen _screen = _AccessScreen.login;

  bool get _demoOnly => widget.authApi == null;

  void _show(_AccessScreen screen) {
    _manualEntry = true;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _screen = screen);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() {
    _show(_AccessScreen.welcome);
  }

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail ?? '');
    if (widget.initialRole != null) {
      _selectedRole = widget.initialRole!;
    } else if (widget.signupConfirmed) {
      _selectedRole = UserRole.terapis;
    }
    if (widget.restoreSession && widget.authApi != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
  }

  Future<void> _restore() async {
    final api = widget.authApi!;
    try {
      final session = await api.restoreMitraSession();
      if (session == null ||
          !mounted ||
          _manualEntry ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      await api.rememberMitraSession(session);
      if (mounted && !_manualEntry) _enterHome(session);
    } catch (_) {
      if (mounted && !_manualEntry) {
        setState(
          () => _errorMessage =
              'Sesi sebelumnya belum dapat dipulihkan. Silakan masuk kembali.',
        );
      }
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (_submitting) return;
    _manualEntry = true;
    setState(() {
      _hasValidated = true;
      _errorMessage = null;
    });
    if (!_formKey.currentState!.validate()) return;

    final api = widget.authApi;
    final email = _email.text.trim();
    if (api == null) return;

    setState(() => _submitting = true);
    final outcome = await api.signIn(
      email: email,
      password: _password.text,
      fallbackRole: _selectedRole,
    );
    if (!mounted) return;

    if (outcome.status == SigninStatus.authenticated &&
        outcome.session != null) {
      final session = outcome.session!;
      if (_selectedRole == UserRole.pelanggan && !session.hasCustomerRole) {
        setState(() {
          _submitting = false;
          _errorMessage =
              'Akun ini bukan akun Pelanggan. Pilih peran yang sesuai atau masuk dengan akun pelanggan.';
        });
        return;
      }
      if (_selectedRole == UserRole.terapis &&
          session.role != UserRole.terapis) {
        setState(() {
          _submitting = false;
          _errorMessage = 'Peran Mitra belum terdaftar untuk akun ini.';
        });
        return;
      }
      if (session.role == UserRole.terapis &&
          (session.refreshToken?.isNotEmpty ?? false)) {
        try {
          await api.rememberMitraSession(session);
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Sesi ini tidak dapat dipulihkan setelah aplikasi ditutup.',
              ),
            ),
          );
        }
        if (!mounted) return;
      }
      if (session.role == UserRole.pelanggan &&
          widget.customerApi != null &&
          (session.accessToken?.isNotEmpty ?? false)) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => CustomerCheckPage(
              session: session,
              customerApi: widget.customerApi!,
              authApi: widget.authApi,
              signupApi: widget.signupApi,
            ),
          ),
        );
        return;
      }
      _enterHome(session);
    } else {
      final codeNote = outcome.httpStatus != null
          ? ' (HTTP ${outcome.httpStatus})'
          : '';
      setState(() {
        _submitting = false;
        _errorMessage = switch (outcome.status) {
          SigninStatus.invalidCredentials =>
            'Email atau kata sandi tidak sesuai$codeNote. Anda tetap bisa memakai data contoh untuk mencoba alur.',
          SigninStatus.invalidRequest =>
            'Periksa kembali format email dan kata sandi Anda$codeNote.',
          _ =>
            'Server belum merespons saat ini$codeNote. Anda tetap bisa masuk dengan data contoh di bawah.',
        };
      });
    }
  }

  void _enterDemo(UserRole role) {
    _manualEntry = true;
    FocusManager.instance.primaryFocus?.unfocus();
    _enterHome(UserSession.demo(role));
  }

  void _enterHome(UserSession session) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HomeShellPage(
          session: session,
          authApi: widget.authApi,
          signupApi: widget.signupApi,
          customerApi: widget.customerApi,
        ),
      ),
    );
  }

  void _openRegister() {
    _manualEntry = true;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartnerRegistrationPage(
          signupApi: widget.signupApi,
          authApi: widget.authApi,
          customerApi: widget.customerApi,
        ),
      ),
    );
  }

  void _openCustomerRegister() {
    _manualEntry = true;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerRegistrationPage(
          signupApi: widget.signupApi,
          authApi: widget.authApi,
          customerApi: widget.customerApi,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: mitraTheme(),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return MitraSurfacePage(
            scrollController: _scroll,
            footerInset: 38,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 19),
                _header(context),
                const SizedBox(height: 13),
                if (_screen == _AccessScreen.register)
                  const SignupProgress(1)
                else
                  const SizedBox(
                    height: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFFCFE1DC),
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                    ),
                  ),
                const SizedBox(height: 27),
                Text(
                  switch (_screen) {
                    _AccessScreen.login =>
                      widget.customerApi?.localRoot != null
                          ? 'Akun Inklusiva · Server lokal'
                          : 'Akun Inklusiva',
                    _AccessScreen.welcome => 'Layanan pijat',
                    _AccessScreen.register => 'Daftar · Langkah 1 dari 4',
                  },
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: mitraTeal,
                  ),
                ),
                const SizedBox(height: 16),
                MitraTitle(switch (_screen) {
                  _AccessScreen.login => 'Masuk',
                  _AccessScreen.welcome => 'Selamat datang',
                  _AccessScreen.register => 'Pilih jenis akun',
                }),
                const SizedBox(height: 14),
                Text(
                  switch (_screen) {
                    _AccessScreen.login =>
                      _demoOnly
                          ? 'Pilih akun contoh untuk membuka alur tiap role.'
                          : 'Masuk dengan akun Inklusiva.',
                    _AccessScreen.welcome =>
                      'Pilih atau layani pesanan pijat dengan akun Inklusiva.',
                    _AccessScreen.register =>
                      'Pilih kegiatan yang ingin kamu lakukan.',
                  },
                  style: theme.textTheme.bodyLarge?.copyWith(color: mitraMuted),
                ),
                if (_screen == _AccessScreen.login) ...[
                  const SizedBox(height: 16),
                  _form(context),
                ],
                if (_screen == _AccessScreen.register) ...[
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const ValueKey('open_customer_register_button'),
                    style: mitraPill(mitraTonal, mitraTealDark),
                    onPressed: _openCustomerRegister,
                    child: const Text('Daftar sebagai pelanggan'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('open_register_button'),
                    style: mitraPill(mitraMint, mitraTealDark),
                    onPressed: _openRegister,
                    child: const Text('Daftar sebagai mitra'),
                  ),
                ],
              ],
            ),
            footer: _footer(),
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context) {
    final brand = Text(
      'Inklusiva',
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
      textAlign: TextAlign.center,
    );
    if (_screen == _AccessScreen.welcome) {
      return SizedBox(height: 44, child: Center(child: brand));
    }
    final back = FilledButton.tonalIcon(
      key: const ValueKey('login_back_button'),
      onPressed: _submitting ? null : _back,
      style: mitraPill(mitraTonal, mitraInk, height: 44),
      icon: const Icon(
        PhosphorIconsRegular.arrowLeft,
        size: 18,
        color: mitraTeal,
      ),
      label: const Text('Kembali'),
    );
    if (MediaQuery.textScalerOf(context).scale(18) > 24) {
      return Row(
        children: [
          back,
          const SizedBox(width: 8),
          Expanded(child: brand),
        ],
      );
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 105),
          child: brand,
        ),
        Align(alignment: Alignment.centerLeft, child: back),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _demoOnly ? 0 : 14,
          vertical: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.signupConfirmed) ...[
              Semantics(
                liveRegion: true,
                child: const Text(
                  'Akun berhasil didaftarkan di server (HTTP 201). Masuk dengan kata sandi Anda.',
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_demoOnly) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    _exampleField(
                      context,
                      'Alamat email',
                      'akun-demo@example.com',
                    ),
                    const SizedBox(height: 14),
                    _exampleField(context, 'Kata sandi', '••••••••'),
                  ],
                ),
              ),
            ] else
              Form(
                key: _formKey,
                autovalidateMode: _hasValidated
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Peran akses', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Row(
                      key: const ValueKey('login_role_choices'),
                      children: [
                        for (final (index, role) in [
                          UserRole.pelanggan,
                          UserRole.terapis,
                        ].indexed) ...[
                          if (index > 0) const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              key: ValueKey('role_${role.name}'),
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(
                                  role.label,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              selected: role == _selectedRole,
                              onSelected: _submitting
                                  ? null
                                  : (_) => setState(() {
                                      _selectedRole = role;
                                      _errorMessage = null;
                                    }),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('login_email'),
                      controller: _email,
                      enabled: !_submitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      decoration: const InputDecoration(
                        labelText: 'Alamat email',
                      ),
                      validator: (value) =>
                          RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(value?.trim() ?? '')
                          ? null
                          : 'Periksa kembali alamat email Anda.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('login_password'),
                      controller: _password,
                      enabled: !_submitting,
                      obscureText: _hidePassword,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submitLogin(),
                      decoration: InputDecoration(
                        labelText: 'Kata sandi',
                        suffixIcon: IconButton(
                          tooltip: _hidePassword
                              ? 'Tampilkan kata sandi'
                              : 'Sembunyikan kata sandi',
                          onPressed: _submitting
                              ? null
                              : () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                          icon: Icon(
                            _hidePassword
                                ? PhosphorIconsRegular.eye
                                : PhosphorIconsRegular.eyeSlash,
                          ),
                        ),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Isi kata sandi Anda.'
                          : null,
                    ),
                  ],
                ),
              ),
            if (_errorMessage case final error?) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
            if (!_demoOnly) ...[
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey('login_submit_button'),
                style: mitraPill(mitraTeal, Colors.white),
                onPressed: _submitting ? null : _submitLogin,
                child: Text(_submitting ? 'Memeriksa akun…' : 'Masuk'),
              ),
            ],
            if (_demoOnly) ...[
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: mitraPanel,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode demo',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: mitraTealDark,
                        ),
                      ),
                      Text(
                        'Tombol di bawah mewakili hasil login dua akun.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: mitraMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _exampleField(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            color: mitraPanel,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Text(
              value,
              style: theme.textTheme.bodyLarge?.copyWith(color: mitraMuted),
            ),
          ),
        ),
      ],
    );
  }

  Widget _footer() {
    if (_screen == _AccessScreen.register) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_screen == _AccessScreen.welcome) ...[
          FilledButton(
            key: const ValueKey('choose_registration_button'),
            style: mitraPill(mitraTeal, Colors.white),
            onPressed: () => _show(_AccessScreen.register),
            child: const Text('Buat akun'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: mitraPill(mitraMint, mitraTealDark),
            onPressed: () => _show(_AccessScreen.login),
            child: const Text('Masuk'),
          ),
        ] else if (_demoOnly) ...[
          FilledButton(
            key: const ValueKey('demo_login_button'),
            style: mitraPill(mitraTeal, Colors.white),
            onPressed: () => _enterDemo(UserRole.pelanggan),
            child: const Text('Masuk sebagai Pelanggan'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const ValueKey('demo_mitra_login_button'),
            style: mitraPill(mitraMint, mitraTealDark),
            onPressed: () => _enterDemo(UserRole.terapis),
            child: const Text('Masuk sebagai Mitra'),
          ),
        ] else ...[
          TextButton(
            key: const ValueKey('demo_login_button'),
            onPressed: _submitting ? null : () => _enterDemo(_selectedRole),
            child: Text('Gunakan data contoh (${_selectedRole.label})'),
          ),
        ],
        if (_screen == _AccessScreen.login) ...[
          const SizedBox(height: 4),
          TextButton(
            key: const ValueKey('login_register_button'),
            onPressed: _submitting ? null : () => _show(_AccessScreen.register),
            child: const Text('Belum punya akun? Buat akun'),
          ),
        ],
      ],
    );
  }
}

enum _AccessScreen { login, welcome, register }
