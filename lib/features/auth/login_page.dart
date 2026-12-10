import 'package:flutter/material.dart';

import '../../app_theme.dart';
import '../customer/customer_api.dart';
import '../customer/customer_check_page.dart';
import '../customer/customer_registration_page.dart';
import '../home/home_shell_page.dart';
import '../partner_registration/partner_registration_page.dart';
import '../partner_registration/registration_widgets.dart';
import '../partner_registration/signup_api.dart';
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
  });

  final AuthApi? authApi;
  final SignupApi? signupApi;
  final CustomerApi? customerApi;
  final String? initialEmail;
  final UserRole? initialRole;
  final bool signupConfirmed;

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
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail ?? '');
    if (widget.initialRole != null) {
      _selectedRole = widget.initialRole!;
    } else if (widget.signupConfirmed) {
      _selectedRole = UserRole.terapis;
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
    setState(() {
      _hasValidated = true;
      _errorMessage = null;
    });
    if (!_formKey.currentState!.validate() || _submitting) return;

    final api = widget.authApi;
    final email = _email.text.trim();
    if (api == null) {
      _enterHome(
        UserSession(
          fullName: email.split('@').first,
          email: email,
          phone: _selectedRole.demoPhone,
          role: _selectedRole,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    final outcome = await api.signIn(
      email: email,
      password: _password.text,
      fallbackRole: _selectedRole,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (outcome.status == SigninStatus.authenticated &&
        outcome.session != null) {
      final session = outcome.session!;
      if (_selectedRole == UserRole.pelanggan && !session.hasCustomerRole) {
        setState(() {
          _errorMessage =
              'Akun ini bukan akun Pelanggan. Pilih peran yang sesuai atau masuk dengan akun pelanggan.';
        });
        return;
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

  void _enterDemo() {
    FocusManager.instance.primaryFocus?.unfocus();
    _enterHome(UserSession.demo(_selectedRole));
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
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartnerRegistrationPage(
          signupApi: widget.signupApi,
          authApi: widget.authApi,
        ),
      ),
    );
  }

  void _openCustomerRegister() {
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 420;
        final tablet = width >= 600 && width < 1060;
        final wide = width >= 1060;
        final textScale = MediaQuery.textScalerOf(context).scale(20) / 20;
        final headerHeight =
            (compact ? 64.0 : 72.0) + (textScale - 1).clamp(0.0, 2.0) * 40;
        final bodyContent = _buildBody(context, compact: compact);

        return Row(
          children: [
            if (wide)
              SizedBox(
                width: (width * .36).clamp(350.0, 470.0),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: _LoginIntro(selectedRole: _selectedRole),
                  ),
                ),
              ),
            Expanded(
              child: Scaffold(
                appBar: PreferredSize(
                  preferredSize: Size.fromHeight(headerHeight),
                  child: SafeArea(
                    bottom: false,
                    child: Container(
                      height: headerHeight,
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 32 : 20,
                      ),
                      decoration: const BoxDecoration(
                        color: BrandColors.cream,
                        border: Border(
                          bottom: BorderSide(color: BrandColors.border),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (Navigator.of(context).canPop()) ...[
                            IconButton(
                              key: const ValueKey('login_back_button'),
                              tooltip: 'Kembali',
                              onPressed: _submitting
                                  ? null
                                  : () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              'Masuk',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          if (!wide && textScale <= 1.3)
                            const Text(
                              appName,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: BrandColors.green,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                body: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact
                        ? 16
                        : tablet
                        ? 32
                        : 40,
                    vertical: compact ? 20 : 28,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: tablet ? 600 : 560,
                      ),
                      child: FocusTraversalGroup(
                        child: tablet
                            ? Container(
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: BrandColors.border,
                                  ),
                                ),
                                child: bodyContent,
                              )
                            : bodyContent,
                      ),
                    ),
                  ),
                ),
                bottomNavigationBar: _buildFooter(wide),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, {required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.signupConfirmed) ...[
          Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BrandColors.paleGreen,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: BrandColors.green.withValues(alpha: .35)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle, color: BrandColors.green, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Akun berhasil didaftarkan di server (HTTP 201). Masuk dengan kata sandi Anda untuk menuju beranda.',
                      style: TextStyle(
                        color: BrandColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            _selectedRole.heroTitle,
            style: compact
                ? Theme.of(context).textTheme.headlineSmall
                : Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _selectedRole.heroSubtitle,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 22),
        Text(
          'Peran akses',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final role in UserRole.values) _roleChip(role, compact),
          ],
        ),
        const SizedBox(height: 20),
        if (_errorMessage case final message?) ...[
          Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BrandColors.error.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: BrandColors.error.withValues(alpha: .35),
                ),
              ),
              child: Text(
                message,
                style: const TextStyle(color: BrandColors.error, fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Form(
          key: _formKey,
          autovalidateMode: _hasValidated
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              LabeledField(
                label: 'Email',
                child: TextFormField(
                  key: const ValueKey('login_email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: const InputDecoration(hintText: 'Alamat email Anda'),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'Isi alamat email Anda.';
                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                      return 'Periksa kembali alamat email Anda.';
                    }
                    return null;
                  },
                ),
              ),
              LabeledField(
                label: 'Kata sandi',
                child: TextFormField(
                  key: const ValueKey('login_password'),
                  controller: _password,
                  obscureText: _hidePassword,
                  enableSuggestions: false,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submitLogin(),
                  decoration: InputDecoration(
                    hintText: 'Masukkan kata sandi',
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: BrandColors.muted,
                        size: 21,
                      ),
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Isi kata sandi Anda.'
                      : null,
                ),
              ),
            ],
          ),
        ),
        Text(
          'Akses terapis dan pengelola diberikan oleh unit organisasi.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('demo_login_button'),
            onPressed: _submitting ? null : _enterDemo,
            icon: const Icon(Icons.play_circle_outline, size: 20),
            label: Text('Gunakan data contoh (${_selectedRole.label})'),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: BrandColors.green,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Belum punya akun?',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Daftar sebagai pelanggan untuk memesan layanan, atau daftar sebagai mitra difabel.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: BrandColors.paleGreen,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton(
                    key: const ValueKey('open_customer_register_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: BrandColors.gold,
                      foregroundColor: BrandColors.ink,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _submitting ? null : _openCustomerRegister,
                    child: const Text('Daftar sebagai pelanggan'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('open_register_button'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: BrandColors.paleGreen),
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _submitting ? null : _openRegister,
                    child: const Text('Daftar sebagai mitra'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _roleChip(UserRole role, bool compact) {
    final selected = role == _selectedRole;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Peran ${role.label}',
      child: InkWell(
        key: ValueKey('role_${role.name}'),
        onTap: _submitting ? null : () => setState(() => _selectedRole = role),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: BoxConstraints(
            minHeight: 48,
            minWidth: compact ? 92 : 112,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? BrandColors.goldSoft : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? BrandColors.gold : BrandColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_circle,
                  size: 16,
                  color: BrandColors.green,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                role.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: BrandColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(bool wide) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: BrandColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 40 : 20,
            vertical: 12,
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('login_submit_button'),
                  onPressed: _submitting ? null : _submitLogin,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(_submitting ? 'Memproses…' : 'Masuk'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginIntro extends StatelessWidget {
  const _LoginIntro({required this.selectedRole});

  final UserRole selectedRole;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: BrandColors.green,
      child: Padding(
        padding: const EdgeInsets.all(44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              appName,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'LAYANAN DARI REKAN DIFABEL',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: BrandColors.goldOnDark,
              ),
            ),
            const SizedBox(height: 64),
            const Text(
              'Pesan layanannya.',
              style: TextStyle(
                fontSize: 34,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: BrandColors.goldOnDark,
              ),
            ),
            const Text(
              'Dapat manfaatnya.',
              style: TextStyle(
                fontSize: 34,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const Text(
              'Bagi berkahnya.',
              style: TextStyle(
                fontSize: 34,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: BrandColors.goldOnDark,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Menghubungkan Anda dengan terapis netra profesional melalui pendampingan unit organisasi terintegrasi.',
              style: TextStyle(
                fontSize: 16,
                height: 1.6,
                color: BrandColors.paleGreen,
              ),
            ),
            const SizedBox(height: 36),
            for (final role in UserRole.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: role == selectedRole
                            ? BrandColors.gold
                            : Colors.transparent,
                        shape: BoxShape.circle,
                        border: role == selectedRole
                            ? null
                            : Border.all(color: BrandColors.paleGreen),
                      ),
                      child: Text(
                        '${role.index + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: role == selectedRole
                              ? BrandColors.ink
                              : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      role.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: role == selectedRole
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: role == selectedRole
                            ? Colors.white
                            : BrandColors.paleGreen,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 44),
            const Divider(color: BrandColors.border),
            const SizedBox(height: 16),
            const Text(
              'Hijau teduh untuk jasa yang terpercaya, emas untuk hubungan yang hangat.',
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: BrandColors.paleGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
