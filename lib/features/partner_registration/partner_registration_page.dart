import 'package:flutter/material.dart';

import '../../app_theme.dart';
import '../auth/auth_api.dart';
import '../auth/login_page.dart';
import 'registration_widgets.dart';
import 'signup_api.dart';

enum _Gender {
  male('L', 'Laki-laki'),
  female('P', 'Perempuan');

  const _Gender(this.code, this.label);
  final String code;
  final String label;
}

class PartnerRegistrationPage extends StatefulWidget {
  const PartnerRegistrationPage({super.key, this.signupApi, this.authApi});

  final SignupApi? signupApi;
  final AuthApi? authApi;

  @override
  State<PartnerRegistrationPage> createState() =>
      _PartnerRegistrationPageState();
}

class _PartnerRegistrationPageState extends State<PartnerRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _bio = TextEditingController();

  _Gender? _gender;
  int _step = 0;
  bool _hidePassword = true;
  bool _hasValidated = false;
  bool _submitting = false;
  bool _accountCreated = false;
  SignupResult? _error;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _password,
      _phone,
      _address,
      _bio,
    ]) {
      controller.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _hasValidated = false;
      _error = null;
      _hidePassword = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    setState(() => _hasValidated = true);
    if (_formKey.currentState!.validate()) _goTo(_step + 1);
  }

  Future<void> _createAccount() async {
    final api = widget.signupApi;
    if (_submitting || _accountCreated || api == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);

    final result = await api.createAccount(
      fullName: _name.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (result == SignupResult.created) {
        _accountCreated = true;
        _password.clear();
      } else {
        _error = result;
      }
    });
  }

  void _goToLoginAfterSignup() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          authApi: widget.authApi,
          signupApi: widget.signupApi,
          initialEmail: _email.text.trim(),
          signupConfirmed: true,
        ),
      ),
      (_) => false,
    );
  }

  String get _phoneNumber => _phone.text.replaceAll(RegExp(r'[\s().-]'), '');

  Map<String, String> get _summary => {
    'Nama lengkap': _name.text.trim(),
    'Email': _email.text.trim(),
    'Nomor ponsel': _phoneNumber,
    'Jenis kelamin': _gender?.label ?? '',
    if (_address.text.trim().isNotEmpty)
      'Alamat domisili': _address.text.trim(),
    if (_bio.text.trim().isNotEmpty) 'Bio': _bio.text.trim(),
  };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting && (_step == 0 || _accountCreated),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_submitting && !_accountCreated && _step > 0) {
          _goTo(_step - 1);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = width < 420;
          final tablet = width >= 600 && width < 1060;
          final wide = width >= 1060;
          final textScale = MediaQuery.textScalerOf(context).scale(20) / 20;
          final headerHeight =
              (compact ? 64.0 : 72.0) + (textScale - 1).clamp(0.0, 2.0) * 40;
          final stepContent = _buildStep(wide: wide, compact: compact);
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
                      child: RegistrationIntro(step: _step),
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
                            if (_step > 0 && !_accountCreated) ...[
                              IconButton(
                                tooltip:
                                    'Kembali ke ${registrationSteps[_step - 1].toLowerCase()}',
                                onPressed: _submitting
                                    ? null
                                    : () => _goTo(_step - 1),
                                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                              ),
                              const SizedBox(width: 6),
                            ] else if (Navigator.of(context).canPop()) ...[
                              IconButton(
                                key: const ValueKey('register_back_button'),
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
                                'Daftar mitra',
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
                                  child: stepContent,
                                )
                              : stepContent,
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
      ),
    );
  }

  Widget _buildStep({required bool wide, required bool compact}) {
    final heading = _accountCreated
        ? 'Akun berhasil dibuat'
        : switch (_step) {
            0 =>
              wide
                  ? 'Buat akun mitra'
                  : 'Keahlian Anda,\nmanfaat untuk sesama.',
            1 => 'Lengkapi profil mitra',
            _ => 'Tinjau pendaftaran',
          };
    final description = _accountCreated
        ? 'Akun untuk ${_email.text.trim()} sudah dibuat. Profil di bawah ini masih berupa draf di halaman ini.'
        : switch (_step) {
            0 =>
              'Masukkan nama, email, dan kata sandi untuk membuat akun mitra.',
            1 =>
              'Isi nomor ponsel dan jenis kelamin. Alamat domisili dan bio boleh dikosongkan.',
            _ =>
              widget.signupApi == null
                  ? 'Koneksi server belum dikonfigurasi. Data hanya ditampilkan di halaman ini.'
                  : 'Periksa isian Anda. Tombol Buat akun mitra akan mengirim data akun. Profil tetap berupa draf di halaman ini.',
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!wide && !_accountCreated) ...[
          RegistrationProgress(current: _step),
          SizedBox(height: compact ? 24 : 32),
        ],
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            heading,
            style: compact
                ? Theme.of(context).textTheme.headlineSmall
                : Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 24),
        if (_accountCreated) ...[
          Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BrandColors.paleGreen,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: BrandColors.green.withValues(alpha: .35),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_outlined, color: BrandColors.green, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bukti API: POST /api/v1/auth/signup berhasil terkirim (HTTP 201).',
                      style: TextStyle(
                        color: BrandColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (_error case final error?) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              _errorMessage(error),
              style: const TextStyle(color: BrandColors.error),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_step == 2)
          RegistrationSummary(values: _summary)
        else
          Form(
            key: _formKey,
            autovalidateMode: _hasValidated
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              children: _step == 0 ? _accountFields() : _profileFields(),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildFooter(bool wide) {
    if (_accountCreated) {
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
                    key: const ValueKey('signup_to_login_button'),
                    onPressed: _goToLoginAfterSignup,
                    child: const Text('Masuk ke akun'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final isReview = _step == 2;
    final localPreview = widget.signupApi == null;
    final editEmail = _error == SignupResult.conflict;
    final editAccount = _error == SignupResult.invalidRequest;
    final label = !isReview
        ? 'Lanjutkan'
        : localPreview
        ? 'Ubah data'
        : editEmail
        ? 'Ubah email'
        : editAccount
        ? 'Ubah data akun'
        : _submitting
        ? 'Membuat akun…'
        : 'Buat akun mitra';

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
                  onPressed: _submitting
                      ? null
                      : !isReview
                      ? _next
                      : localPreview || editEmail || editAccount
                      ? () => _goTo(0)
                      : _createAccount,
                  child: Semantics(liveRegion: true, child: Text(label)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _accountFields() => [
    _field(
      id: 'name',
      label: 'Nama lengkap',
      placeholder: 'Nama sesuai identitas',
      controller: _name,
      autofillHint: AutofillHints.name,
      validator: (value) {
        final name = value?.trim() ?? '';
        if (name.isEmpty) return 'Isi nama lengkap Anda.';
        if (name.runes.length > 120) return 'Nama mitra maksimal 120 karakter.';
        return null;
      },
    ),
    _field(
      id: 'email',
      label: 'Email',
      placeholder: 'Alamat email Anda',
      controller: _email,
      keyboard: TextInputType.emailAddress,
      autofillHint: AutofillHints.email,
      validator: (value) {
        final email = value?.trim() ?? '';
        if (email.isEmpty) return 'Isi alamat email Anda.';
        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
          return 'Periksa kembali alamat email Anda.';
        }
        return null;
      },
    ),
    _field(
      id: 'password',
      label: 'Kata sandi',
      placeholder: 'Buat kata sandi',
      controller: _password,
      password: true,
      validator: (value) => value == null || value.trim().isEmpty
          ? 'Buat kata sandi Anda.'
          : null,
    ),
  ];

  List<Widget> _profileFields() => [
    _field(
      id: 'phone',
      label: 'Nomor ponsel',
      placeholder: '08xxxxxxxxxx',
      controller: _phone,
      keyboard: TextInputType.phone,
      autofillHint: AutofillHints.telephoneNumber,
      validator: (value) {
        if ((value ?? '').trim().isEmpty) return 'Isi nomor ponsel Anda.';
        if (!RegExp(r'^\+?[0-9]+$').hasMatch(_phoneNumber)) {
          return 'Periksa kembali nomor ponsel Anda.';
        }
        return null;
      },
    ),
    LabeledField(
      label: 'Jenis kelamin',
      child: DropdownButtonFormField<String>(
        key: const ValueKey('gender'),
        initialValue: _gender?.code,
        isExpanded: true,
        itemHeight: null,
        hint: const Text('Pilih jenis kelamin'),
        items: _Gender.values
            .map(
              (gender) => DropdownMenuItem(
                value: gender.code,
                child: Text(gender.label),
              ),
            )
            .toList(),
        onChanged: (code) => setState(
          () => _gender = _Gender.values.firstWhere(
            (gender) => gender.code == code,
          ),
        ),
        validator: (code) => code == null ? 'Pilih jenis kelamin Anda.' : null,
      ),
    ),
    _field(
      id: 'address',
      label: 'Alamat domisili (opsional)',
      placeholder: 'Jalan, nomor rumah, dan kecamatan',
      controller: _address,
      keyboard: TextInputType.multiline,
      lines: 2,
    ),
    _field(
      id: 'bio',
      label: 'Bio (opsional)',
      placeholder: 'Ceritakan singkat tentang keahlian Anda',
      controller: _bio,
      keyboard: TextInputType.multiline,
      lines: 3,
    ),
  ];

  Widget _field({
    required String id,
    required String label,
    required String placeholder,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType? keyboard,
    String? autofillHint,
    int lines = 1,
    bool password = false,
  }) {
    return LabeledField(
      label: label,
      child: TextFormField(
        key: ValueKey(id),
        controller: controller,
        keyboardType: keyboard,
        textInputAction: lines > 1
            ? TextInputAction.newline
            : password
            ? TextInputAction.done
            : TextInputAction.next,
        autofillHints: autofillHint == null ? null : [autofillHint],
        obscureText: password && _hidePassword,
        enableSuggestions: !password,
        autocorrect: !password && keyboard != TextInputType.emailAddress,
        maxLines: lines,
        validator: validator,
        decoration: InputDecoration(
          hintText: placeholder,
          suffixIcon: password
              ? IconButton(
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
                )
              : null,
        ),
      ),
    );
  }

  String _errorMessage(SignupResult error) => switch (error) {
    SignupResult.invalidRequest =>
      'Server menolak data akun. Kembali ke tahap Akun dan periksa isian Anda.',
    SignupResult.conflict =>
      'Email ini sudah terdaftar. Gunakan email lain jika ingin membuat akun baru.',
    SignupResult.uncertain =>
      'Status pembuatan akun belum diketahui. Periksa apakah akun sudah ada sebelum mencoba lagi.',
    _ => 'Pendaftaran tidak dapat diproses saat ini. Coba lagi nanti.',
  };
}
