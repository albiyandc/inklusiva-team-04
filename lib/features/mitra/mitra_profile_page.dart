import 'package:flutter/material.dart';

import '../auth/auth_models.dart';
import '../customer/location_service.dart';
import '../demo_orders/demo_order_pages.dart';
import 'mitra_api.dart';
import 'mitra_surface_page.dart';
import 'mitra_theme.dart';

class MitraProfilePage extends StatefulWidget {
  const MitraProfilePage({
    super.key,
    required this.session,
    required this.profile,
    required this.first,
    required this.onSave,
  });

  final UserSession session;
  final MitraProfile? profile;
  final bool first;
  final Future<MitraProfile> Function(MitraProfile) onSave;

  @override
  State<MitraProfilePage> createState() => _MitraProfilePageState();
}

class _MitraProfilePageState extends State<MitraProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.profile?.name ?? widget.session.fullName,
  );
  late final _email = TextEditingController(
    text: widget.profile?.email ?? widget.session.email,
  );
  late final _phone = TextEditingController(text: widget.profile?.phone);
  late final _bio = TextEditingController(text: widget.profile?.bio);
  late String? _gender = switch (widget.profile?.gender) {
    'L' => 'L',
    'P' => 'P',
    _ => null,
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await widget.onSave(
        MitraProfile(
          id: widget.profile?.id ?? 0,
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          gender: _gender!,
          bio: _bio.text.trim(),
          address: widget.profile?.address ?? '',
          verification: widget.profile?.verification ?? '',
        ),
      );
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is MitraApiException
            ? error.message
            : 'Profil belum dapat disimpan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => OrderScaffold(
    title: widget.first ? 'Lengkapi profil' : 'Edit profil',
    kicker: widget.first ? 'Profil Mitra' : 'Mitra',
    children: [
      if (widget.first) const Text('Nama dan email diambil dari akun.'),
      const SizedBox(height: 12),
      _ProfileCard(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                readOnly: widget.first,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Isi nama lengkap.' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _email,
                readOnly: widget.first,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Alamat email'),
                validator: (value) =>
                    RegExp(
                      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                    ).hasMatch(value!.trim())
                    ? null
                    : 'Masukkan alamat email yang valid.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor HP'),
                validator: (value) =>
                    RegExp(r'^\d{10,15}$').hasMatch(value!.trim())
                    ? null
                    : 'Nomor HP harus berisi 10–15 digit. Masukkan nomor aktif tanpa spasi atau tanda hubung.',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _gender,
                decoration: const InputDecoration(labelText: 'Jenis kelamin'),
                items: const [
                  DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                  DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                ],
                onChanged: _saving ? null : (value) => _gender = value,
                validator: (value) =>
                    value == null ? 'Pilih jenis kelamin.' : null,
              ),
              if (!widget.first) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bio,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    helperText: 'Opsional',
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (_error != null)
                Semantics(liveRegion: true, child: Text(_error!)),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: mitraPill(mitraTeal, Colors.white),
                child: Text(_saving ? 'Menyimpan profil…' : 'Simpan profil'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class MitraLocationPage extends StatefulWidget {
  const MitraLocationPage({
    super.key,
    required this.profile,
    required this.local,
    required this.first,
    required this.service,
    required this.onSave,
  });

  final MitraProfile? profile;
  final bool local;
  final bool first;
  final LocationService service;
  final Future<MitraProfile> Function(
    String address,
    String latitude,
    String longitude,
  )
  onSave;

  @override
  State<MitraLocationPage> createState() => _MitraLocationPageState();
}

class _MitraLocationPageState extends State<MitraLocationPage> {
  final _form = GlobalKey<FormState>();
  late final _address = TextEditingController(text: widget.profile?.address);
  bool _busy = false;
  LocationFetchStatus? _locationProblem;
  String? _error;
  MitraProfile? _saved;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _locationProblem = null;
    });
    try {
      final address = _address.text.trim();
      final location = widget.local
          ? const LocationFetchResult.success(latitude: '', longitude: '')
          : await widget.service.fetchCurrentLocation();
      if (!mounted) return;
      if (location.status != LocationFetchStatus.success) {
        setState(() {
          _busy = false;
          _locationProblem = location.status;
        });
        return;
      }
      final result = await widget.onSave(
        address,
        location.latitude!,
        location.longitude!,
      );
      if (mounted) {
        setState(() {
          _saved = result;
          _busy = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is MitraApiException
            ? error.message
            : 'Lokasi belum dapat disimpan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_saved case final profile?) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) Navigator.pop(context, profile);
        },
        child: OrderScaffold(
          title: 'Lokasi tersimpan',
          kicker: 'Profil Mitra',
          children: [
            Text(profile.address),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, profile),
              style: mitraPill(mitraTeal, Colors.white),
              child: Text(
                widget.first ? 'Ke beranda Mitra' : 'Kembali ke pengaturan',
              ),
            ),
          ],
        ),
      );
    }
    return OrderScaffold(
      title: widget.first ? 'Atur lokasi' : 'Perbarui lokasi',
      kicker: 'Profil Mitra',
      children: [
        Text(
          widget.local
              ? 'Gunakan alamat contoh untuk akun demo.'
              : 'Isi alamat domisili. Aplikasi mengambil koordinat GPS ketika Anda menyimpan lokasi.',
        ),
        const SizedBox(height: 12),
        _ProfileCard(
          child: Form(
            key: _form,
            child: TextFormField(
              controller: _address,
              minLines: 2,
              maxLines: 4,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Alamat domisili'),
              validator: (value) =>
                  value!.trim().isEmpty ? 'Isi alamat domisili.' : null,
            ),
          ),
        ),
        if (_locationProblem case final status?)
          Semantics(
            liveRegion: true,
            child: Text(switch (status) {
              LocationFetchStatus.permissionDenied =>
                'Izin lokasi ditolak. Izinkan akses saat mencoba lagi.',
              LocationFetchStatus.permissionDeniedForever =>
                'Izin lokasi diblokir. Izinkan akses lokasi di pengaturan aplikasi.',
              LocationFetchStatus.serviceDisabled =>
                'GPS belum aktif. Aktifkan layanan lokasi lalu coba lagi.',
              _ =>
                'Koordinat belum ditemukan. Coba lagi di lokasi dengan sinyal GPS lebih baik.',
            }),
          ),
        if (_error != null) Semantics(liveRegion: true, child: Text(_error!)),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : _save,
          style: mitraPill(mitraTeal, Colors.white),
          child: Text(_busy ? 'Menyimpan lokasi…' : 'Simpan lokasi'),
        ),
        if (widget.first)
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Nanti'),
          ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );
}
