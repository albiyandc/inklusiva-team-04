import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../auth/login_page.dart';
import '../customer/customer_api.dart';
import '../mitra/mitra_surface_page.dart';
import 'signup_progress.dart';
import '../mitra/mitra_theme.dart';
import '../mitra/motion/mitra_motion.dart';
import 'signup_api.dart';

class PartnerRegistrationPage extends AccountRegistrationPage {
  const PartnerRegistrationPage({
    super.key,
    super.signupApi,
    super.authApi,
    super.customerApi,
  }) : super(customer: false);
}

class AccountRegistrationPage extends StatefulWidget {
  const AccountRegistrationPage({
    required this.customer,
    super.key,
    this.signupApi,
    this.authApi,
    this.customerApi,
  });

  final bool customer;
  final SignupApi? signupApi;
  final AuthApi? authApi;
  final CustomerApi? customerApi;

  @override
  State<AccountRegistrationPage> createState() => _AccountRegistrationState();
}

class _AccountRegistrationState extends State<AccountRegistrationPage> {
  bool get customer => widget.customer;
  bool _hideConfirmation = true;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  int _step = 0;
  bool _hidden = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _goTo(int step, {String? error}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _error = error;
    });
  }

  Future<void> _next() async {
    if (_submitting || !_form.currentState!.validate()) return;
    if (_step < 2) {
      _goTo(_step + 1);
      return;
    }
    final api = widget.signupApi;
    if (api == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final create = customer ? api.createCustomerAccount : api.createAccount;
    final result = await create(
      fullName: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result == SignupResult.created) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => LoginPage(
            authApi: widget.authApi,
            signupApi: widget.signupApi,
            customerApi: widget.customerApi,
            initialEmail: _email.text.trim(),
            initialRole: customer ? UserRole.pelanggan : UserRole.terapis,
            signupConfirmed: true,
          ),
        ),
        (_) => false,
      );
      return;
    }
    final message = switch (result) {
      SignupResult.conflict =>
        'Email ini sudah terdaftar. Gunakan alamat lain atau masuk dengan akun yang sudah ada.',
      SignupResult.invalidRequest =>
        'Server menolak data akun. Periksa kembali isian Anda.',
      SignupResult.uncertain =>
        'Status pembuatan akun belum diketahui. Periksa apakah akun sudah ada sebelum mencoba lagi.',
      SignupResult.roleNotConfigured =>
        'Pendaftaran Mitra belum tersedia. ID role Mitra belum dikonfigurasi.',
      _ => 'Pendaftaran belum dapat diproses. Coba lagi.',
    };
    _goTo(result == SignupResult.conflict ? 1 : _step, error: message);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: mitraTheme(),
    child: PopScope(
      canPop: _step == 0 && !_submitting,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_submitting && _step > 0) _goTo(_step - 1);
      },
      child: Builder(
        builder: (context) => MitraSurfacePage(
          footer: const SizedBox.shrink(),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 19),
              Stack(
                alignment: Alignment.center,
                children: [
                  if (MediaQuery.textScalerOf(context).scale(18) <= 24 &&
                      MediaQuery.sizeOf(context).width >= 360)
                    Text(
                      'Inklusiva',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(fontSize: 18),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      key: ValueKey(
                        customer
                            ? 'customer_register_back_button'
                            : 'partner_register_back_button',
                      ),
                      style: mitraPill(mitraTonal, mitraInk, height: 44),
                      onPressed: _submitting
                          ? null
                          : () {
                              if (_step > 0) {
                                _goTo(_step - 1);
                              } else {
                                Navigator.maybePop(context);
                              }
                            },
                      icon: const Icon(
                        PhosphorIconsRegular.arrowLeft,
                        size: 18,
                        color: mitraTeal,
                      ),
                      label: const Text('Kembali'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              SignupProgress(_step + 2),
              const SizedBox(height: 27),
              Semantics(
                liveRegion: true,
                child: Text(
                  'Daftar ${customer ? "Pelanggan" : "Mitra"} · Langkah ${_step + 2} dari 4',
                  style: Theme.of(
                    context,
                  ).textTheme.labelMedium?.copyWith(color: mitraTeal),
                ),
              ),
              const SizedBox(height: 16),
              MitraTitle(switch (_step) {
                0 => 'Siapa nama lengkapmu?',
                1 => 'Apa alamat emailmu?',
                _ => 'Buat kata sandi',
              }),
              const SizedBox(height: 24),
              SurfaceReveal(
                key: ValueKey(_step),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_step == 0)
                        TextFormField(
                          key: ValueKey(customer ? 'cust_reg_name' : 'name'),
                          controller: _name,
                          maxLength: customer ? 250 : 120,
                          onFieldSubmitted: (_) => _next(),
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nama lengkap',
                          ),
                          validator: (value) => value!.trim().isEmpty
                              ? 'Isi nama lengkap Anda.'
                              : null,
                        ),
                      if (_step == 1)
                        TextFormField(
                          key: ValueKey(customer ? 'cust_reg_email' : 'email'),
                          onFieldSubmitted: (_) => _next(),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Alamat email',
                          ),
                          validator: (value) => value!.trim().isEmpty
                              ? 'Isi alamat email Anda.'
                              : RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(value.trim())
                              ? null
                              : 'Periksa kembali alamat email Anda.',
                        ),
                      if (_step == 2) ...[
                        TextFormField(
                          key: ValueKey(
                            customer ? 'cust_reg_password' : 'password',
                          ),
                          textInputAction: TextInputAction.next,
                          controller: _password,
                          obscureText: _hidden,
                          decoration: InputDecoration(
                            labelText: 'Kata sandi',
                            helperText: 'Gunakan minimal 8 karakter.',
                            helperMaxLines: 3,
                            suffixIcon: IconButton(
                              tooltip: _hidden
                                  ? 'Tampilkan kata sandi'
                                  : 'Sembunyikan kata sandi',
                              onPressed: () =>
                                  setState(() => _hidden = !_hidden),
                              icon: Icon(
                                _hidden
                                    ? PhosphorIconsRegular.eye
                                    : PhosphorIconsRegular.eyeSlash,
                              ),
                            ),
                          ),
                          validator: (value) => value!.trim().isEmpty
                              ? 'Isi kata sandi Anda.'
                              : value.length < 8
                              ? 'Gunakan minimal 8 karakter.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: ValueKey(
                            customer
                                ? 'cust_reg_confirm_password'
                                : 'confirmation',
                          ),
                          controller: _confirmation,
                          obscureText: _hideConfirmation,
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              tooltip: _hideConfirmation
                                  ? 'Tampilkan konfirmasi'
                                  : 'Sembunyikan konfirmasi',
                              onPressed: () => setState(
                                () => _hideConfirmation = !_hideConfirmation,
                              ),
                              icon: Icon(
                                _hideConfirmation
                                    ? PhosphorIconsRegular.eye
                                    : PhosphorIconsRegular.eyeSlash,
                              ),
                            ),
                            labelText: 'Konfirmasi kata sandi',
                          ),
                          validator: (value) =>
                              value!.isEmpty || value != _password.text
                              ? (customer
                                    ? 'Konfirmasi kata sandi tidak sama.'
                                    : 'Ulangi kata sandi yang sama.')
                              : null,
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Semantics(liveRegion: true, child: Text(_error!)),
                      ],
                      if (_step == 2 && widget.signupApi == null) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Koneksi server belum dikonfigurasi. Kembali ke layar masuk untuk mencoba akun contoh.',
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (_step < 2 || widget.signupApi != null)
                        FilledButton(
                          key: customer
                              ? const ValueKey('cust_reg_submit_button')
                              : null,
                          style: mitraPill(
                            _step < 2 ? mitraMint : mitraTeal,
                            _step < 2 ? mitraTealDark : Colors.white,
                          ),
                          onPressed: _submitting ? null : _next,
                          child: Text(
                            _submitting
                                ? 'Membuat akun…'
                                : _step < 2
                                ? 'Lanjutkan'
                                : customer
                                ? 'Buat akun pelanggan'
                                : 'Buat akun mitra',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
