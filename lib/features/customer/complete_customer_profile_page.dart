import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app_theme.dart';
import '../mitra/mitra_surface_page.dart';
import '../auth/auth_api.dart';
import '../auth/auth_models.dart';
import '../auth/login_page.dart';
import '../home/home_shell_page.dart';
import '../partner_registration/registration_widgets.dart';
import '../partner_registration/signup_api.dart';
import 'customer_api.dart';
import 'customer_models.dart';

enum _CustomerGender {
  male('L', 'Laki-laki'),
  female('P', 'Perempuan');

  const _CustomerGender(this.code, this.label);
  final String code;
  final String label;
}

class CompleteCustomerProfilePage extends StatefulWidget {
  const CompleteCustomerProfilePage({
    super.key,
    required this.session,
    required this.userId,
    required this.customerApi,
    this.authApi,
    this.signupApi,
  });

  final UserSession session;
  final int userId;
  final CustomerApi customerApi;
  final AuthApi? authApi;
  final SignupApi? signupApi;

  @override
  State<CompleteCustomerProfilePage> createState() =>
      _CompleteCustomerProfilePageState();
}

class _CompleteCustomerProfilePageState
    extends State<CompleteCustomerProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final TextEditingController _name;
  late final TextEditingController _email;
  final _phone = TextEditingController();
  final _bio = TextEditingController();
  final _address = TextEditingController();

  _CustomerGender? _gender;
  bool _hasValidated = false;
  bool _submitting = false;
  String? _formError;
  String? _emailServerError;
  String? _phoneServerError;

  @override
  void initState() {
    super.initState();
    final initialName = widget.session.fullName == UserRole.pelanggan.demoName
        ? ''
        : widget.session.fullName;
    _name = TextEditingController(text: initialName);
    _email = TextEditingController(text: widget.session.email);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _bio.dispose();
    _address.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _logout() {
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

  Future<void> _submit() async {
    setState(() {
      _hasValidated = true;
      _formError = null;
      _emailServerError = null;
      _phoneServerError = null;
    });
    if (!_formKey.currentState!.validate() || _submitting) return;

    setState(() => _submitting = true);
    final payload = CreateCustomerPayload(
      idUser: widget.userId,
      namaLengkap: _name.text.trim(),
      email: _email.text.trim(),
      noHp: _phone.text.trim(),
      jenisKelamin: _gender!.code,
      bio: _bio.text.trim(),
      alamatDomisili: _address.text.trim(),
    );

    final outcome = await widget.customerApi.createCustomer(
      payload: payload,
      accessToken: widget.session.accessToken,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (outcome.status == CreateCustomerStatus.created &&
        outcome.profile != null) {
      final profile = outcome.profile!;
      final updatedSession = widget.session.copyWith(
        userId: widget.userId,
        fullName: profile.namaLengkap.isNotEmpty
            ? profile.namaLengkap
            : payload.namaLengkap,
        email: profile.email.isNotEmpty ? profile.email : payload.email,
        phone: profile.noHp.isNotEmpty ? profile.noHp : payload.noHp,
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

    if (outcome.status == CreateCustomerStatus.conflict) {
      final field = outcome.conflictField ?? CustomerConflictField.unknown;
      setState(() {
        if (field == CustomerConflictField.email) {
          _emailServerError = 'Email ini sudah digunakan pelanggan lain.';
          _formError = 'Email sudah terdaftar pada data pelanggan lain.';
        } else if (field == CustomerConflictField.phone) {
          _phoneServerError = 'Nomor HP ini sudah digunakan pelanggan lain.';
          _formError = 'Nomor HP sudah terdaftar pada data pelanggan lain.';
        } else {
          _emailServerError = 'Periksa apakah email sudah dipakai akun lain.';
          _phoneServerError =
              'Periksa apakah nomor HP sudah dipakai akun lain.';
          _formError =
              'Email atau nomor HP sudah dipakai pelanggan lain. Ubah data yang bertanda merah lalu kirim ulang.';
        }
      });
      _formKey.currentState?.validate();
      if (_scroll.hasClients) _scroll.jumpTo(0);
      return;
    }

    setState(() {
      _formError = switch (outcome.status) {
        CreateCustomerStatus.invalidRequest =>
          'Data tidak valid atau akun pengguna tidak dikenali (HTTP 400). Periksa kembali isian Anda.',
        _ =>
          'Gagal menyimpan data pelanggan saat ini${outcome.httpStatus != null ? ' (HTTP ${outcome.httpStatus})' : ''}. Periksa koneksi lalu coba lagi.',
      };
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    // Prevent returning to Beranda before the customer profile is saved.
    return PopScope(
      canPop: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final compact = width < 420;
          final tablet = width >= 600 && width < 1060;
          final wide = width >= 1060;
          final textScale = MediaQuery.textScalerOf(context).scale(20) / 20;
          final headerHeight =
              (compact ? 64.0 : 72.0) + (textScale - 1).clamp(0.0, 2.0) * 40;
          final bodyContent = _buildBody(context);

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
                      child: const _CompleteProfileIntro(),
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
                            Expanded(
                              child: Text(
                                'Lengkapi data pelanggan',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            TextButton.icon(
                              key: const ValueKey(
                                'complete_profile_logout_button',
                              ),
                              onPressed: _submitting ? null : _logout,
                              icon: const Icon(
                                PhosphorIconsRegular.signOut,
                                size: 18,
                              ),
                              label: const Text('Keluar'),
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
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MitraTitle('Satu langkah lagi\nsebelum memesan.'),
        const SizedBox(height: 8),
        Text(
          'Lengkapi data pelanggan berikut agar mitra dan unit pendamping dapat melayani pesanan Anda dengan tepat.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 22),
        if (_formError case final message?) ...[
          Semantics(
            liveRegion: true,
            child: Container(
              key: const ValueKey('complete_profile_error_banner'),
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
                    PhosphorIconsRegular.warningCircle,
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
        Form(
          key: _formKey,
          autovalidateMode: _hasValidated
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledField(
                label: 'Nama lengkap',
                child: TextFormField(
                  key: const ValueKey('customer_nama_lengkap'),
                  controller: _name,
                  enabled: !_submitting,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  maxLength: 120,
                  decoration: const InputDecoration(
                    hintText: 'Nama sesuai identitas',
                    counterText: '',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Isi nama lengkap Anda.';
                    if (text.runes.length > 120) {
                      return 'Nama lengkap maksimal 120 karakter.';
                    }
                    return null;
                  },
                ),
              ),
              LabeledField(
                label: 'Email',
                child: TextFormField(
                  key: const ValueKey('customer_email'),
                  controller: _email,
                  enabled: !_submitting,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  onChanged: (_) {
                    if (_emailServerError != null) {
                      setState(() => _emailServerError = null);
                    }
                  },
                  decoration: const InputDecoration(
                    hintText: 'Alamat email Anda',
                  ),
                  validator: (value) {
                    if (_emailServerError != null) return _emailServerError;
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
                label: 'Nomor HP',
                child: TextFormField(
                  key: const ValueKey('customer_no_hp'),
                  controller: _phone,
                  enabled: !_submitting,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  onChanged: (_) {
                    if (_phoneServerError != null) {
                      setState(() => _phoneServerError = null);
                    }
                  },
                  decoration: const InputDecoration(
                    hintText: 'Contoh: 081234567890',
                  ),
                  validator: (value) {
                    if (_phoneServerError != null) return _phoneServerError;
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Isi nomor HP Anda.';
                    if (!RegExp(r'^[0-9]+$').hasMatch(text)) {
                      return 'Nomor HP hanya boleh berisi angka, contoh 081234567890.';
                    }
                    if (text.length < 8) {
                      return 'Nomor HP terlalu pendek.';
                    }
                    return null;
                  },
                ),
              ),
              LabeledField(
                label: 'Jenis kelamin',
                child: FormField<_CustomerGender>(
                  key: const ValueKey('customer_jenis_kelamin'),
                  initialValue: _gender,
                  validator: (_) =>
                      _gender == null ? 'Pilih jenis kelamin Anda.' : null,
                  builder: (state) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            for (final gender in _CustomerGender.values) ...[
                              if (gender.index > 0) const SizedBox(width: 12),
                              Expanded(
                                child: _genderOption(
                                  gender: gender,
                                  selected: _gender == gender,
                                  hasError: state.hasError,
                                  onSelect: () {
                                    setState(() => _gender = gender);
                                    state.didChange(gender);
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (state.hasError) ...[
                          const SizedBox(height: 8),
                          Text(
                            state.errorText!,
                            style: const TextStyle(
                              color: BrandColors.error,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              LabeledField(
                label: 'Bio (opsional)',
                child: TextFormField(
                  key: const ValueKey('customer_bio'),
                  controller: _bio,
                  enabled: !_submitting,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Kebutuhan khusus atau preferensi layanan, misalnya pijat punggung',
                  ),
                ),
              ),
              LabeledField(
                label: 'Alamat domisili (opsional)',
                child: TextFormField(
                  key: const ValueKey('customer_alamat_domisili'),
                  controller: _address,
                  enabled: !_submitting,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Alamat yang akan menjadi lokasi layanan',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _genderOption({
    required _CustomerGender gender,
    required bool selected,
    required bool hasError,
    required VoidCallback onSelect,
  }) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: gender.label,
      child: InkWell(
        key: ValueKey('gender_${gender.code}'),
        onTap: _submitting ? null : onSelect,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? BrandColors.paleGreen : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: hasError
                  ? BrandColors.error
                  : selected
                  ? BrandColors.green
                  : BrandColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? PhosphorIconsRegular.radioButton
                    : PhosphorIconsRegular.circle,
                size: 20,
                color: selected ? BrandColors.green : BrandColors.muted,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  gender.label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: BrandColors.ink,
                  ),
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
                  key: const ValueKey('complete_profile_submit_button'),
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
                              Text('Menyimpan data…'),
                            ],
                          )
                        : const Text('Simpan data pelanggan'),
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

class _CompleteProfileIntro extends StatelessWidget {
  const _CompleteProfileIntro();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: BrandColors.green,
      child: Padding(
        padding: EdgeInsets.all(44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appName,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'LAYANAN DARI REKAN DIFABEL',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: BrandColors.goldOnDark,
              ),
            ),
            SizedBox(height: 64),
            Text(
              'Profil lengkap,\nlayanan lebih tepat.',
              style: TextStyle(
                fontSize: 34,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 20),
            Text(
              'Nomor HP dan alamat domisili membantu unit pendamping mengoordinasikan jadwal layanan ke lokasi Anda.',
              style: TextStyle(
                fontSize: 16,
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
