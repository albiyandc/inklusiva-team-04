import 'package:flutter/material.dart';

import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../auth/login_page.dart';
import '../customer/customer_api.dart';
import '../demo_orders/demo_order_pages.dart';
import '../mitra/mitra_theme.dart';
import 'signup_api.dart';

class PartnerRegistrationPage extends StatefulWidget {
  const PartnerRegistrationPage({
    super.key,
    this.signupApi,
    this.authApi,
    this.customerApi,
  });

  final SignupApi? signupApi;
  final AuthApi? authApi;
  final CustomerApi? customerApi;

  @override
  State<PartnerRegistrationPage> createState() =>
      _PartnerRegistrationPageState();
}

class _PartnerRegistrationPageState extends State<PartnerRegistrationPage> {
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
    final result = await api.createAccount(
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
            initialRole: UserRole.terapis,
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
      child: OrderScaffold(
        title: switch (_step) {
          0 => 'Siapa nama lengkapmu?',
          1 => 'Apa alamat emailmu?',
          _ => 'Buat kata sandi',
        },
        children: [
          Semantics(
            liveRegion: true,
            child: Text('Daftar Mitra · Langkah ${_step + 1} dari 3'),
          ),
          const SizedBox(height: 16),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_step == 0)
                  TextFormField(
                    key: const ValueKey('name'),
                    controller: _name,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama lengkap',
                    ),
                    validator: (value) =>
                        value!.trim().isEmpty ? 'Isi nama lengkap Anda.' : null,
                  ),
                if (_step == 1)
                  TextFormField(
                    key: const ValueKey('email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Alamat email',
                    ),
                    validator: (value) =>
                        RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(value!.trim())
                        ? null
                        : 'Periksa kembali alamat email Anda.',
                  ),
                if (_step == 2) ...[
                  TextFormField(
                    key: const ValueKey('password'),
                    controller: _password,
                    obscureText: _hidden,
                    decoration: InputDecoration(
                      labelText: 'Kata sandi',
                      helperText: 'Gunakan minimal 8 karakter.',
                      suffixIcon: IconButton(
                        tooltip: _hidden
                            ? 'Tampilkan kata sandi'
                            : 'Sembunyikan kata sandi',
                        onPressed: () => setState(() => _hidden = !_hidden),
                        icon: Icon(
                          _hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) => value!.length < 8
                        ? 'Gunakan minimal 8 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('confirmation'),
                    controller: _confirmation,
                    obscureText: _hidden,
                    decoration: const InputDecoration(
                      labelText: 'Konfirmasi kata sandi',
                    ),
                    validator: (value) =>
                        value!.isEmpty || value != _password.text
                        ? 'Ulangi kata sandi yang sama.'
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
                    onPressed: _submitting ? null : _next,
                    child: Text(
                      _submitting
                          ? 'Membuat akun…'
                          : _step < 2
                          ? 'Lanjutkan'
                          : 'Buat akun mitra',
                    ),
                  ),
                if (_step > 0) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _submitting ? null : () => _goTo(_step - 1),
                    child: const Text('Kembali'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
