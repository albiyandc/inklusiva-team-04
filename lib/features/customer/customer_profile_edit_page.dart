import 'package:flutter/material.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import 'customer_models.dart';
import 'customer_surface_page.dart';

class CustomerProfileEditPage extends StatefulWidget {
  const CustomerProfileEditPage({
    super.key,
    required this.profile,
    required this.demo,
  });

  final CustomerProfile profile;
  final bool demo;

  @override
  State<CustomerProfileEditPage> createState() =>
      _CustomerProfileEditPageState();
}

class _CustomerProfileEditPageState extends State<CustomerProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.namaLengkap);
  late final _email = TextEditingController(text: widget.profile.email);
  late final _phone = TextEditingController(text: widget.profile.noHp);
  late final _bio = TextEditingController(text: widget.profile.bio);
  late final _address = TextEditingController(
    text: widget.profile.alamatDomisili,
  );
  late String? _gender = switch (widget.profile.jenisKelamin.toUpperCase()) {
    'L' => 'L',
    'P' => 'P',
    _ => null,
  };

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _bio.dispose();
    _address.dispose();
    super.dispose();
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    final updated = CustomerProfile(
      id: widget.profile.id,
      idUser: widget.profile.idUser,
      kodeCustomer: widget.profile.kodeCustomer,
      namaLengkap: _name.text.trim(),
      email: _email.text.trim(),
      noHp: _phone.text.trim(),
      jenisKelamin: _gender ?? widget.profile.jenisKelamin,
      bio: _bio.text.trim(),
      alamatDomisili: _address.text.trim(),
      latitude: widget.profile.latitude,
      longitude: widget.profile.longitude,
      totalPesananSelesai: widget.profile.totalPesananSelesai,
      statusVerifikasi: widget.profile.statusVerifikasi,
    );
    Navigator.of(context).pop<CustomerProfile>(updated);
  }

  @override
  Widget build(BuildContext context) => CustomerSurfacePage(
    title: 'Edit profil',
    kicker: widget.demo
        ? 'Pelanggan · Mode demo'
        : 'Profil · Perubahan sesi ini',
    footer: FilledButton(
      key: const ValueKey('customer_profile_save_button'),
      onPressed: _save,
      style: mitraPill(mitraTeal, Colors.white),
      child: Text(widget.demo ? 'Simpan profil' : 'Simpan untuk sesi ini'),
    ),
    children: [
      if (!widget.demo) ...[
        Semantics(
          liveRegion: true,
          child: const CustomerPanel(
            color: mitraPanel,
            child: Text(
              'API saat ini belum menyediakan endpoint untuk menyimpan perubahan profil. Perubahan ini hanya berlaku selama sesi aktif.',
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const ValueKey('customer_edit_name'),
              controller: _name,
              maxLength: 120,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nama lengkap'),
              validator: (value) =>
                  value?.trim().isNotEmpty == true ? null : 'Isi nama lengkap.',
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('customer_edit_email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              maxLength: 254,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Alamat email'),
              validator: (value) {
                final email = value?.trim() ?? '';
                return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                    ? null
                    : 'Masukkan alamat email yang valid.';
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('customer_edit_phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 15,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nomor HP'),
              validator: (value) =>
                  RegExp(r'^\d{10,15}$').hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Nomor HP harus berisi 10–15 digit.',
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: const ValueKey('customer_edit_gender'),
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Jenis kelamin'),
              items: const [
                DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                DropdownMenuItem(value: 'P', child: Text('Perempuan')),
              ],
              onChanged: (value) => setState(() => _gender = value),
              validator: (value) =>
                  value == null ? 'Pilih jenis kelamin.' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('customer_edit_bio'),
              controller: _bio,
              minLines: 2,
              maxLines: 4,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Bio',
                helperText: 'Opsional',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('customer_edit_address'),
              controller: _address,
              minLines: 2,
              maxLines: 4,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Alamat domisili',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
