import 'package:flutter/material.dart';

import '../../app_theme.dart';
import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../auth/login_page.dart';
import '../partner_registration/registration_widgets.dart';
import '../partner_registration/signup_api.dart';
import 'customer_api.dart';

class CustomerRegistrationPage extends StatefulWidget {
  const CustomerRegistrationPage({
    super.key,
    this.signupApi,
    this.authApi,
    this.customerApi,
  });

  final SignupApi? signupApi;
  final AuthApi? authApi;
  final CustomerApi? customerApi;

  @override
  State<CustomerRegistrationPage> createState() =>
      _CustomerRegistrationPageState();
}

class _CustomerRegistrationPageState extends State<CustomerRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _hasValidated = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _hasValidated = true;
      _errorMessage = null;
    });
    if (!_formKey.currentState!.validate() || _submitting) return;

    final api = widget.signupApi;
    if (api == null) {
      setState(() {
        _errorMessage =
            'Koneksi server belum dikonfigurasi. Tidak dapat mengirim pendaftaran.';
      });
      return;
    }

    setState(() => _submitting = true);
    final result = await api.createCustomerAccount(
      fullName: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (result == SignupResult.created) {
      final email = _email.text.trim();
      _password.clear();
      _confirmPassword.clear();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => LoginPage(
            authApi: widget.authApi,
            signupApi: widget.signupApi,
            customerApi: widget.customerApi,
            initialEmail: email,
            initialRole: UserRole.pelanggan,
            signupConfirmed: true,
          ),
        ),
        (_) => false,
      );
      return;
    }

    setState(() {
      _errorMessage = switch (result) {
        SignupResult.invalidRequest =>
          'Data pendaftaran tidak valid. Periksa nama, email, dan kata sandi Anda.',
        SignupResult.conflict =>
          'Email ini sudah terdaftar. Gunakan email lain atau masuk ke akun Anda.',
        _ => 'Server belum merespons saat ini. Coba beberapa saat lagi.',
      };
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 420;
        final tablet = width >= 600;
        final textScale = MediaQuery.textScalerOf(context).scale(20) / 20;
        final headerHeight =
            (compact ? 64.0 : 72.0) + (textScale - 1).clamp(0.0, 2.0) * 40;

        final content = _buildContent(context, compact: compact);

        return Scaffold(
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(headerHeight),
            child: SafeArea(
              bottom: false,
              child: Container(
                height: headerHeight,
                padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 24),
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
                        key: const ValueKey('customer_register_back_button'),
                        tooltip: 'Kembali ke masuk',
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        'Daftar pelanggan',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (textScale <= 1.3)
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
              horizontal: compact ? 16 : 28,
              vertical: compact ? 20 : 28,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: tablet ? 600 : 560),
                child: FocusTraversalGroup(
                  child: tablet
                      ? Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: BrandColors.border),
                          ),
                          child: content,
                        )
                      : content,
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildFooter(tablet),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, {required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Buat akun pelanggan',
            style: compact
                ? Theme.of(context).textTheme.headlineSmall
                : Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Daftar untuk memesan layanan pijat dari mitra terpercaya.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 22),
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
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: BrandColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: BrandColors.error,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Form(
          key: _formKey,
          autovalidateMode: _hasValidated
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              LabeledField(
                label: 'Nama lengkap',
                child: TextFormField(
                  key: const ValueKey('cust_reg_name'),
                  controller: _name,
                  enabled: !_submitting,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: const InputDecoration(
                    hintText: 'Nama sesuai identitas',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Isi nama lengkap Anda.';
                    if (text.runes.length > 250) {
                      return 'Nama lengkap maksimal 250 karakter.';
                    }
                    return null;
                  },
                ),
              ),
              LabeledField(
                label: 'Email',
                child: TextFormField(
                  key: const ValueKey('cust_reg_email'),
                  controller: _email,
                  enabled: !_submitting,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: const InputDecoration(
                    hintText: 'Alamat email Anda',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Isi alamat email Anda.';
                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
                      return 'Format email tidak valid.';
                    }
                    return null;
                  },
                ),
              ),
              LabeledField(
                label: 'Kata sandi',
                child: TextFormField(
                  key: const ValueKey('cust_reg_password'),
                  controller: _password,
                  enabled: !_submitting,
                  obscureText: _hidePassword,
                  enableSuggestions: false,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'Minimal 8 karakter',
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
                  validator: (value) {
                    final text = value ?? '';
                    if (text.trim().isEmpty) return 'Isi kata sandi Anda.';
                    if (text.length < 8) {
                      return 'Kata sandi minimal 8 karakter.';
                    }
                    return null;
                  },
                ),
              ),
              LabeledField(
                label: 'Konfirmasi kata sandi',
                child: TextFormField(
                  key: const ValueKey('cust_reg_confirm_password'),
                  controller: _confirmPassword,
                  enabled: !_submitting,
                  obscureText: _hideConfirmPassword,
                  enableSuggestions: false,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: 'Ulangi kata sandi',
                    suffixIcon: IconButton(
                      tooltip: _hideConfirmPassword
                          ? 'Tampilkan konfirmasi kata sandi'
                          : 'Sembunyikan konfirmasi kata sandi',
                      onPressed: () => setState(
                        () => _hideConfirmPassword = !_hideConfirmPassword,
                      ),
                      icon: Icon(
                        _hideConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: BrandColors.muted,
                        size: 21,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Ulangi kata sandi Anda.';
                    }
                    if (value != _password.text) {
                      return 'Konfirmasi kata sandi tidak sama.';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).maybePop(),
            child: const Text('Sudah punya akun? Masuk'),
          ),
        ),
      ],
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
                  key: const ValueKey('cust_reg_submit_button'),
                  onPressed: _submitting ? null : _submit,
                  child: Semantics(
                    liveRegion: true,
                    child: _submitting
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: BrandColors.ink,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Mendaftarkan akun…'),
                            ],
                          )
                        : const Text('Daftar sebagai pelanggan'),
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
