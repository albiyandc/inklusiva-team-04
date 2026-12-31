import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../auth/auth_models.dart';
import '../customer/location_service.dart';
import '../demo_orders/demo_order_pages.dart';
import '../shared/osm_location_picker.dart';
import '../shared/service_catalog.dart';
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
  late final _bankName = TextEditingController(text: widget.profile?.bankName);
  late final _bankAccountNumber = TextEditingController(
    text: widget.profile?.bankAccountNumber,
  );
  late String? _gender = switch (widget.profile?.gender) {
    'L' => 'L',
    'P' => 'P',
    _ => null,
  };
  late String _photoUrl = widget.profile?.photoUrl ?? '';
  late String _availability = widget.profile?.availability ?? 'Tersedia';
  late final List<ServiceOption> _services = List.of(
    widget.profile?.services.isNotEmpty == true
        ? widget.profile!.services
        : defaultServiceOptions,
  );
  bool _saving = false;
  bool _pickingPhoto = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _bio.dispose();
    _bankName.dispose();
    _bankAccountNumber.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_pickingPhoto || _saving) return;
    setState(() {
      _pickingPhoto = true;
      _error = null;
    });
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 900 * 1024) {
        if (mounted) {
          setState(
            () => _error =
                'Ukuran foto terlalu besar. Pilih foto di bawah 900 KB.',
          );
        }
        return;
      }
      final mime = picked.mimeType?.startsWith('image/') == true
          ? picked.mimeType!
          : 'image/jpeg';
      if (mounted) {
        setState(() => _photoUrl = 'data:$mime;base64,${base64Encode(bytes)}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Foto belum dapat dipilih. Coba file lain.');
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _editService([int? index]) async {
    final existing = index != null ? _services[index] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final durationCtrl = TextEditingController(
      text: (existing?.durationMinutes ?? 60).toString(),
    );
    final priceCtrl = TextEditingController(
      text: (existing?.price ?? 75000).toString(),
    );
    final dialogForm = GlobalKey<FormState>();
    final saved = await showDialog<ServiceOption>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'Tambah layanan' : 'Ubah layanan'),
        content: Form(
          key: dialogForm,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama layanan'),
                maxLength: 80,
                validator: (v) =>
                    v?.trim().isNotEmpty == true ? null : 'Isi nama layanan.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: durationCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Durasi (menit)'),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  return (n != null && n >= 15 && n <= 300)
                      ? null
                      : 'Isi 15–300 menit.';
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  return (n != null && n >= 0) ? null : 'Isi harga valid.';
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (!dialogForm.currentState!.validate()) return;
              Navigator.pop(
                context,
                ServiceOption(
                  name: nameCtrl.text.trim(),
                  durationMinutes: int.parse(durationCtrl.text.trim()),
                  price: int.parse(priceCtrl.text.trim()),
                ),
              );
            },
            style: mitraPill(mitraTeal, Colors.white, height: 44),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    durationCtrl.dispose();
    priceCtrl.dispose();
    if (saved == null || !mounted) return;
    setState(() {
      if (index != null) {
        _services[index] = saved;
      } else {
        _services.add(saved);
      }
    });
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
          bankName: _bankName.text.trim(),
          bankAccountNumber: _bankAccountNumber.text.trim(),
          address: widget.profile?.address ?? '',
          verification: widget.profile?.verification ?? '',
          photoUrl: _photoUrl,
          availability: _availability,
          latitude: widget.profile?.latitude ?? '',
          longitude: widget.profile?.longitude ?? '',
          services: _services.isNotEmpty ? _services : defaultServiceOptions,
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
              Row(
                children: [
                  MitraAvatar(
                    name: _name.text.trim().isNotEmpty
                        ? _name.text.trim()
                        : 'Mitra',
                    photoUrl: _photoUrl,
                    size: 68,
                    verified: widget.profile?.verification == 'approved',
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Foto profil Mitra',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Foto yang jelas meningkatkan kepercayaan pelanggan.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              key: const ValueKey('mitra_pick_photo_button'),
                              onPressed: _pickingPhoto || _saving
                                  ? null
                                  : _pickPhoto,
                              icon: const Icon(
                                PhosphorIconsRegular.camera,
                                size: 16,
                              ),
                              label: Text(
                                _pickingPhoto ? 'Memuat…' : 'Pilih foto',
                              ),
                            ),
                            if (_photoUrl.isNotEmpty)
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() => _photoUrl = ''),
                                child: const Text('Hapus'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                icon: const Icon(PhosphorIconsRegular.caretDown),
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
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('mitra_bank_name'),
                controller: _bankName,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Nama bank',
                  hintText: 'Contoh: BCA',
                ),
                validator: (value) =>
                    value?.trim().isNotEmpty == true ? null : 'Isi nama bank.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const ValueKey('mitra_bank_account_number'),
                controller: _bankAccountNumber,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Nomor rekening',
                  hintText: 'Contoh: 1234789304358',
                ),
                validator: (value) {
                  final accountNumber = value?.trim() ?? '';
                  if (accountNumber.isEmpty) return 'Isi nomor rekening.';
                  return RegExp(r'^\d{6,30}$').hasMatch(accountNumber)
                      ? null
                      : 'Nomor rekening harus berisi 6–30 digit.';
                },
              ),
              if (!widget.first) ...[
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('mitra_bio'),
                  controller: _bio,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    helperText: 'Opsional',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Status ketersediaan',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final option in const ['Tersedia', 'Tutup sementara'])
                      ChoiceChip(
                        label: Text(option),
                        selected: _availability == option,
                        selectedColor: mitraMint,
                        onSelected: _saving
                            ? null
                            : (_) => setState(() => _availability = option),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Layanan & harga',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey('mitra_add_service_button'),
                      onPressed: _saving ? null : () => _editService(),
                      icon: const Icon(PhosphorIconsRegular.plus, size: 16),
                      label: const Text('Tambah'),
                    ),
                  ],
                ),
                for (var i = 0; i < _services.length; i++)
                  Container(
                    margin: EdgeInsets.only(
                      bottom: i == _services.length - 1 ? 0 : 4,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: mitraSurface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(i == 0 ? 18 : 8),
                        bottom: Radius.circular(
                          i == _services.length - 1 ? 18 : 8,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _services[i].name,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${_services[i].durationMinutes} mnt · ${formatRupiah(_services[i].price)}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: mitraTealDark),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ubah layanan',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: const Icon(
                            PhosphorIconsRegular.pencilSimple,
                            size: 18,
                          ),
                          onPressed: _saving ? null : () => _editService(i),
                        ),
                        if (_services.length > 1)
                          IconButton(
                            tooltip: 'Hapus layanan',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(
                              PhosphorIconsRegular.trash,
                              size: 18,
                            ),
                            onPressed: _saving
                                ? null
                                : () => setState(() => _services.removeAt(i)),
                          ),
                      ],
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
  late String _latitude = widget.profile?.latitude ?? '';
  late String _longitude = widget.profile?.longitude ?? '';
  bool _busy = false;
  LocationFetchStatus? _locationProblem;
  String? _error;
  MitraProfile? _saved;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _useGps() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _locationProblem = null;
      _error = null;
    });
    final location = await widget.service.fetchCurrentLocation();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (location.status == LocationFetchStatus.success &&
          location.latitude != null &&
          location.longitude != null) {
        _latitude = location.latitude!;
        _longitude = location.longitude!;
      } else {
        _locationProblem = location.status;
      }
    });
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
      final result = await widget.onSave(address, _latitude, _longitude);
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
              : 'Isi alamat domisili. Pin peta bersifat opsional jika GPS belum tersedia.',
        ),
        const SizedBox(height: 12),
        if (!widget.local) ...[
          OsmLocationPicker(
            latitude: _latitude,
            longitude: _longitude,
            onSelected: (lat, lng) => setState(() {
              _latitude = lat;
              _longitude = lng;
            }),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _useGps,
            icon: const Icon(PhosphorIconsRegular.crosshair, size: 16),
            label: const Text('Ambil dari GPS perangkat'),
          ),
          const SizedBox(height: 12),
        ],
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
