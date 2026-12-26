import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app_theme.dart';
import '../mitra/mitra_surface_page.dart';
import '../partner_registration/registration_widgets.dart';
import '../shared/osm_location_picker.dart';
import 'customer_api.dart';
import 'customer_models.dart';
import 'location_service.dart';

class CustomerLocationPage extends StatefulWidget {
  const CustomerLocationPage({
    super.key,
    required this.profile,
    required this.accessToken,
    required this.customerApi,
    this.locationService = const GeolocatorLocationService(),
  });

  final CustomerProfile profile;
  final String accessToken;
  final CustomerApi customerApi;
  final LocationService locationService;

  @override
  State<CustomerLocationPage> createState() => _CustomerLocationPageState();
}

class _CustomerLocationPageState extends State<CustomerLocationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _address;

  bool _hasValidated = false;
  bool _fetchingGps = false;
  bool _submitting = false;
  LocationFetchStatus? _gpsIssue;
  String? _gpsMessage;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _latitude = TextEditingController(text: widget.profile.latitude);
    _longitude = TextEditingController(text: widget.profile.longitude);
    _address = TextEditingController(text: widget.profile.alamatDomisili);
  }

  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    _address.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _fetchGps() async {
    if (_fetchingGps || _submitting) return;
    setState(() {
      _fetchingGps = true;
      _gpsIssue = null;
      _gpsMessage = null;
      _submitError = null;
    });

    final result = await widget.locationService.fetchCurrentLocation();
    if (!mounted) return;

    setState(() {
      _fetchingGps = false;
      if (result.status == LocationFetchStatus.success &&
          result.latitude != null &&
          result.longitude != null) {
        _latitude.text = result.latitude!;
        _longitude.text = result.longitude!;
        _gpsMessage =
            'Koordinat GPS berhasil diambil (${result.latitude}, ${result.longitude}).';
      } else {
        _gpsIssue = result.status;
      }
    });
  }

  Future<void> _submit() async {
    setState(() {
      _hasValidated = true;
      _submitError = null;
    });
    if (!_formKey.currentState!.validate() || _submitting || _fetchingGps) {
      return;
    }

    setState(() => _submitting = true);
    final payload = UpdateCustomerLocationPayload(
      idUser: widget.profile.idUser,
      latitude: _latitude.text.trim(),
      longitude: _longitude.text.trim(),
      alamatDomisili: _address.text.trim(),
    );

    final outcome = await widget.customerApi.updateCustomerLocation(
      payload: payload,
      accessToken: widget.accessToken,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (outcome.status == UpdateLocationStatus.updated) {
      final updated =
          outcome.profile ??
          widget.profile.copyWith(
            latitude: payload.latitude,
            longitude: payload.longitude,
            alamatDomisili: payload.alamatDomisili,
          );
      Navigator.of(context).pop<CustomerProfile>(updated);
      return;
    }

    setState(() {
      _submitError = switch (outcome.status) {
        UpdateLocationStatus.invalidRequest =>
          'Data lokasi tidak valid (HTTP 400). Pastikan koordinat dan alamat sudah benar.',
        UpdateLocationStatus.notFound =>
          'Data pelanggan tidak ditemukan di server (HTTP 404). Lengkapi profil terlebih dahulu.',
        UpdateLocationStatus.unauthorized =>
          'Sesi masuk telah berakhir (HTTP 401). Silakan masuk kembali.',
        _ =>
          'Gagal menyimpan lokasi saat ini${outcome.httpStatus != null ? ' (HTTP ${outcome.httpStatus})' : ''}. Periksa koneksi lalu coba lagi.',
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
        final content = _buildContent(context);

        return Scaffold(
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(headerHeight),
            child: SafeArea(
              bottom: false,
              child: Container(
                height: headerHeight,
                padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 24),
                decoration: const BoxDecoration(
                  color: BrandColors.cream,
                  border: Border(bottom: BorderSide(color: BrandColors.border)),
                ),
                child: Row(
                  children: [
                    FilledButton.tonalIcon(
                      key: const ValueKey('location_back_button'),
                      style: mitraPill(mitraTonal, mitraInk, height: 44),
                      label: const Text('Kembali'),
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        PhosphorIconsRegular.arrowLeft,
                        size: 18,
                        color: BrandColors.green,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Atur lokasi saya',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (textScale <= 1.3 && width >= 500)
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

  Widget _buildContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MitraTitle('Lokasi layanan Anda'),
        const SizedBox(height: 8),
        Text(
          'Pilih titik di peta OpenStreetMap, ambil dari GPS, atau isi alamat domisili saja. Koordinat kini bersifat opsional.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: BrandColors.muted),
        ),
        const SizedBox(height: 16),
        OsmLocationPicker(
          latitude: _latitude.text,
          longitude: _longitude.text,
          onSelected: (lat, lng) {
            setState(() {
              _latitude.text = lat;
              _longitude.text = lng;
              _gpsIssue = null;
              _gpsMessage = lat.isNotEmpty
                  ? 'Pin peta dipilih ($lat, $lng).'
                  : null;
            });
          },
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BrandColors.paleGreen,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BrandColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    PhosphorIconsRegular.crosshair,
                    color: BrandColors.green,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Aplikasi memerlukan izin lokasi perangkat untuk membaca titik latitude dan longitude saat ini.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: BrandColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('fetch_gps_button'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: BrandColors.green,
                    side: const BorderSide(color: BrandColors.green),
                  ),
                  onPressed: _fetchingGps || _submitting ? null : _fetchGps,
                  icon: _fetchingGps
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: BrandColors.green,
                          ),
                        )
                      : const Icon(PhosphorIconsRegular.crosshair, size: 18),
                  label: Text(
                    _fetchingGps
                        ? 'Mengambil koordinat GPS…'
                        : 'Ambil koordinat GPS',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_gpsMessage case final message?) ...[
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const ValueKey('gps_success_banner'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BrandColors.paleGreen,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: BrandColors.green.withValues(alpha: .35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    PhosphorIconsRegular.checkCircle,
                    color: BrandColors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: BrandColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_gpsIssue case final issue?) ...[
          const SizedBox(height: 14),
          _buildGpsIssueBanner(issue),
        ],
        if (_submitError case final error?) ...[
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const ValueKey('location_submit_error_banner'),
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
                      error,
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
        ],
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          autovalidateMode: _hasValidated
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              LabeledField(
                label: 'Latitude (opsional)',
                child: TextFormField(
                  key: const ValueKey('location_latitude'),
                  controller: _latitude,
                  enabled: !_submitting,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: -6.200000',
                    counterText: '',
                  ),
                  validator: (value) => _validateCoordinate(
                    value,
                    label: 'Latitude',
                    min: -90,
                    max: 90,
                  ),
                ),
              ),
              LabeledField(
                label: 'Longitude (opsional)',
                child: TextFormField(
                  key: const ValueKey('location_longitude'),
                  controller: _longitude,
                  enabled: !_submitting,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: 106.816666',
                    counterText: '',
                  ),
                  validator: (value) => _validateCoordinate(
                    value,
                    label: 'Longitude',
                    min: -180,
                    max: 180,
                  ),
                ),
              ),
              LabeledField(
                label: 'Alamat domisili',
                child: TextFormField(
                  key: const ValueKey('location_alamat_domisili'),
                  controller: _address,
                  enabled: !_submitting,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Jalan, nomor rumah, RT/RW, dan kecamatan',
                  ),
                  validator: (value) {
                    if ((value?.trim() ?? '').isEmpty) {
                      return 'Isi alamat domisili sebagai lokasi layanan.';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGpsIssueBanner(LocationFetchStatus issue) {
    final (title, detail, actionLabel, onAction) = switch (issue) {
      LocationFetchStatus.serviceDisabled => (
        'Layanan lokasi (GPS) mati',
        'Aktifkan GPS pada perangkat Anda, lalu tekan Ambil koordinat GPS kembali.',
        kIsWeb ? null : 'Buka pengaturan lokasi',
        kIsWeb ? null : widget.locationService.openLocationSettings,
      ),
      LocationFetchStatus.permissionDenied => (
        'Lokasi belum tersedia',
        'Aktifkan izin lokasi di Android, lalu coba lagi. Anda juga dapat mengisi alamat secara manual.',
        'Coba lagi',
        _fetchGps,
      ),
      LocationFetchStatus.permissionDeniedForever => (
        'Izin lokasi ditolak permanen',
        'Aktifkan izin lokasi untuk aplikasi ini di pengaturan perangkat atau browser Anda.',
        kIsWeb ? null : 'Buka pengaturan aplikasi',
        kIsWeb ? null : widget.locationService.openAppSettings,
      ),
      _ => (
        'Gagal mengambil koordinat GPS',
        'Pastikan sinyal lokasi tersedia lalu coba lagi, atau isi koordinat secara manual.',
        'Coba lagi',
        _fetchGps,
      ),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('gps_error_banner'),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: BrandColors.goldSoft,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: BrandColors.gold),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  PhosphorIconsRegular.gpsSlash,
                  color: BrandColors.ink,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: BrandColors.ink,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        style: const TextStyle(
                          color: BrandColors.ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: BrandColors.ink,
                  side: const BorderSide(color: BrandColors.ink),
                ),
                onPressed: _fetchingGps ? null : onAction,
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String? _validateCoordinate(
    String? value, {
    required String label,
    required double min,
    required double max,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.length > 20) return '$label maksimal 20 karakter.';
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < min || parsed > max) {
      return '$label harus berupa angka antara $min dan $max.';
    }
    return null;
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
                  key: const ValueKey('save_location_button'),
                  onPressed: _submitting || _fetchingGps ? null : _submit,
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
                              Text('Menyimpan lokasi…'),
                            ],
                          )
                        : const Text('Simpan lokasi'),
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
