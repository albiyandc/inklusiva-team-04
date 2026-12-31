import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../demo_orders/demo_order_store.dart';
import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import '../mitra/motion/mitra_motion.dart';
import '../shared/osm_location_picker.dart';
import '../shared/service_catalog.dart';
import 'customer_models.dart';
import 'customer_surface_page.dart';

class CustomerOrderFlowPage extends StatefulWidget {
  const CustomerOrderFlowPage({
    super.key,
    required this.customer,
    required this.mitra,
    required this.mitraName,
    this.initialAddress = '',
    this.initialLatitude = '',
    this.initialLongitude = '',
    this.services = defaultServiceOptions,
    this.mitraPhotoUrl = '',
    this.loadMitraBankDetails,
    this.store,
  });

  final String customer;
  final String mitra;
  final String mitraName;
  final String initialAddress;
  final String initialLatitude;
  final String initialLongitude;
  final List<ServiceOption> services;
  final String mitraPhotoUrl;
  final Future<MitraBankDetails?> Function()? loadMitraBankDetails;
  final DemoOrderStore? store;

  @override
  State<CustomerOrderFlowPage> createState() => _CustomerOrderFlowPageState();
}

class _CustomerOrderFlowPageState extends State<CustomerOrderFlowPage> {
  final _formKey = GlobalKey<FormState>();
  late final _schedule = TextEditingController();
  late final _address = TextEditingController(text: widget.initialAddress);
  final _notes = TextEditingController();
  late ServiceOption _selectedService = widget.services.isNotEmpty
      ? widget.services.first
      : defaultServiceOptions.first;
  String _paymentMethod = paymentMethods.first;
  DateTime? _selectedDate;
  String? _selectedSlot;
  late String _latitude = widget.initialLatitude;
  late String _longitude = widget.initialLongitude;
  bool _showMap = false;
  bool _reviewing = false;
  bool _saving = false;
  bool _loadingBankDetails = false;
  MitraBankDetails? _bankDetails;
  String? _bankDetailsError;
  int _bankDetailsRequest = 0;
  String? _sendError;

  DemoOrderStore get _store => widget.store ?? DemoOrderStore.shared;

  @override
  void dispose() {
    _schedule.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _syncSchedule() {
    if (_selectedDate != null && _selectedSlot != null) {
      _schedule.text =
          '${formatIndonesianDate(_selectedDate!)}, pukul $_selectedSlot';
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      helpText: 'Pilih tanggal layanan',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
      _selectedSlot ??= timeSlots.first;
      _syncSchedule();
    });
  }

  void _selectPaymentMethod(String method) {
    if (_saving) return;
    final request = ++_bankDetailsRequest;
    setState(() {
      _paymentMethod = method;
      _bankDetailsError = null;
      if (method != 'Transfer bank') {
        _loadingBankDetails = false;
      } else {
        _bankDetails = null;
        _loadingBankDetails = true;
      }
    });
    if (method != 'Transfer bank') return;

    final load = widget.loadMitraBankDetails;
    if (load == null) {
      setState(() {
        _loadingBankDetails = false;
        _bankDetailsError =
            'Detail rekening Mitra belum tersedia pada koneksi ini. Pilih Tunai di tempat.';
      });
      return;
    }
    unawaited(_loadBankDetails(load, request));
  }

  Future<void> _loadBankDetails(
    Future<MitraBankDetails?> Function() load,
    int request,
  ) async {
    try {
      final details = await load();
      if (!mounted ||
          request != _bankDetailsRequest ||
          _paymentMethod != 'Transfer bank') {
        return;
      }
      setState(() {
        _loadingBankDetails = false;
        _bankDetails = details;
        if (details == null) {
          _bankDetailsError =
              'Rekening Mitra belum tersedia. Pilih Tunai di tempat atau coba lagi.';
        }
      });
    } catch (_) {
      if (!mounted ||
          request != _bankDetailsRequest ||
          _paymentMethod != 'Transfer bank') {
        return;
      }
      setState(() {
        _loadingBankDetails = false;
        _bankDetailsError =
            'Detail rekening belum dapat dimuat. Periksa koneksi atau pilih Tunai di tempat.';
      });
    }
  }

  void _reviewOrder() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_paymentMethod == 'Transfer bank' && _bankDetails == null) {
      if (!_loadingBankDetails) {
        setState(
          () => _bankDetailsError ??=
              'Muat detail rekening Mitra sebelum melanjutkan.',
        );
      }
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sendError = null;
      _reviewing = true;
    });
  }

  Future<void> _sendOrder() async {
    if (_saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _sendError = null;
    });

    try {
      await _store.load();
      final previousIds = _store
          .forCustomer(widget.customer)
          .map((order) => order.id)
          .toSet();
      await _store.create(
        customer: widget.customer,
        mitra: widget.mitra,
        mitraName: widget.mitraName,
        schedule: _schedule.text.trim(),
        address: _address.text.trim(),
        serviceName: _selectedService.name,
        durationMinutes: _selectedService.durationMinutes,
        price: _selectedService.price,
        paymentMethod: _paymentMethod,
        notes: _notes.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
      );
      final created = _store
          .forCustomer(widget.customer)
          .where((order) => !previousIds.contains(order.id));
      if (created.isEmpty) throw StateError('Pesanan baru tidak ditemukan.');
      if (!mounted) return;
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => CustomerOrderDetailPage(
            customer: widget.customer,
            orderId: created.first.id,
            store: _store,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _sendError = 'Data pesanan masih tersimpan. Coba kirim lagi.';
        });
      }
      return;
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _bankDetailsPanel(BuildContext context) {
    if (_loadingBankDetails) {
      return Semantics(
        liveRegion: true,
        child: CustomerPanel(
          color: mitraPanel,
          child: Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Memuat rekening Mitra…',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final details = _bankDetails;
    if (details != null) {
      return CustomerPanel(
        color: mitraPanel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rekening Mitra',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            SelectableText(
              details.formattedAccount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: mitraTealDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      liveRegion: true,
      child: CustomerPanel(
        color: const Color(0xFFFFEDD5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _bankDetailsError ??
                  'Detail rekening Mitra belum tersedia. Pilih Tunai di tempat.',
              style: const TextStyle(color: Color(0xFF7C2D12)),
            ),
            if (widget.loadMitraBankDetails != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _saving
                      ? null
                      : () => _selectPaymentMethod('Transfer bank'),
                  child: const Text('Coba lagi'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SurfaceReveal(
    key: ValueKey(_reviewing),
    child: CustomerSurfacePage(
      title: _reviewing ? 'Tinjau pesanan' : 'Isi detail pesanan',
      kicker: _store.isServer
          ? 'Pesanan · Server lokal'
          : 'Pesanan · Mode demo',
      onBack: _reviewing
          ? () => setState(() {
              _reviewing = false;
              _sendError = null;
            })
          : () => Navigator.maybePop(context),
      footer: FilledButton(
        key: ValueKey(
          _reviewing
              ? 'customer_order_send_button'
              : 'customer_order_review_button',
        ),
        onPressed: _saving || _loadingBankDetails
            ? null
            : (_reviewing ? _sendOrder : _reviewOrder),
        style: mitraPill(mitraTeal, Colors.white),
        child: _saving
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('Mengirim pesanan…'),
                ],
              )
            : Text(_reviewing ? 'Kirim pesanan' : 'Tinjau pesanan'),
      ),
      children: [
        if (_reviewing) ...[
          Text('Pastikan rincian pesanan sudah benar sebelum dikirim.'),
          const SizedBox(height: 16),
          CustomerPanel(
            color: mitraPanel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MitraAvatar(
                      name: widget.mitraName,
                      photoUrl: widget.mitraPhotoUrl,
                      size: 44,
                      verified: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.mitraName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${_selectedService.name} · ${_selectedService.durationMinutes} mnt',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: Color(0xFFB8CECA)),
                CustomerSummaryRow(
                  label: 'Jadwal',
                  value: _schedule.text.trim(),
                ),
                CustomerSummaryRow(
                  label: 'Alamat layanan',
                  value: _address.text.trim(),
                ),
                if (_latitude.isNotEmpty && _longitude.isNotEmpty)
                  CustomerSummaryRow(
                    label: 'Pin peta (OSM)',
                    value: '$_latitude, $_longitude',
                  ),
                CustomerSummaryRow(
                  label: 'Metode pembayaran',
                  value: _paymentMethod,
                ),
                if (_paymentMethod == 'Transfer bank' && _bankDetails != null)
                  CustomerSummaryRow(
                    label: 'Rekening Mitra',
                    value: _bankDetails!.formattedAccount,
                  ),
                if (_notes.text.trim().isNotEmpty)
                  CustomerSummaryRow(
                    label: 'Catatan',
                    value: _notes.text.trim(),
                  ),
                const Divider(height: 16, color: Color(0xFFB8CECA)),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Total bayar',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      formatRupiah(_selectedService.price),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: mitraTealDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_sendError != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: CustomerPanel(
                color: const Color(0xFFFFDAD6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pesanan belum terkirim',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF410002),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _sendError!,
                      style: const TextStyle(color: Color(0xFF410002)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ] else ...[
          Row(
            children: [
              MitraAvatar(
                name: widget.mitraName,
                photoUrl: widget.mitraPhotoUrl,
                size: 48,
                verified: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.mitraName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Text(
                      'Pilih layanan, jadwal, alamat, dan pembayaran.',
                      style: TextStyle(color: mitraMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '1. Pilih layanan',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < widget.services.length; i++)
                  Builder(
                    builder: (context) {
                      final service = widget.services[i];
                      final selected = _selectedService == service;
                      final isFirst = i == 0;
                      final isLast = i == widget.services.length - 1;
                      final radius = BorderRadius.vertical(
                        top: Radius.circular(isFirst ? 20 : 8),
                        bottom: Radius.circular(isLast ? 20 : 8),
                      );
                      return Padding(
                        padding: EdgeInsets.only(bottom: isLast ? 0 : 4),
                        child: Semantics(
                          button: true,
                          selected: selected,
                          inMutuallyExclusiveGroup: true,
                          child: Material(
                            color: selected
                                ? mitraMint.withValues(alpha: 0.55)
                                : Colors.white,
                            borderRadius: radius,
                            child: InkWell(
                              borderRadius: radius,
                              onTap: _saving
                                  ? null
                                  : () => setState(
                                      () => _selectedService = service,
                                    ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: radius,
                                  border: selected
                                      ? Border.all(color: mitraTeal, width: 1.5)
                                      : null,
                                ),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final compact =
                                        constraints.maxWidth < 280 ||
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(14) >
                                            18;
                                    final details = Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          service.name,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        Text(
                                          '${service.durationMinutes} menit',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    );
                                    final price = Text(
                                      formatRupiah(service.price),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: mitraTealDark,
                                      ),
                                    );
                                    final icon = Icon(
                                      selected
                                          ? PhosphorIconsFill.checkCircle
                                          : PhosphorIconsRegular.circle,
                                      color: selected
                                          ? mitraTeal
                                          : const Color(0xFF526461),
                                      size: 20,
                                    );
                                    if (compact) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              icon,
                                              const SizedBox(width: 10),
                                              Expanded(child: details),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: price,
                                          ),
                                        ],
                                      );
                                    }
                                    return Row(
                                      children: [
                                        icon,
                                        const SizedBox(width: 10),
                                        Expanded(child: details),
                                        const SizedBox(width: 10),
                                        price,
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 16),
                Text(
                  '2. Pilih jadwal',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickDate,
                  icon: const Icon(
                    PhosphorIconsRegular.calendarBlank,
                    size: 18,
                  ),
                  label: Text(
                    _selectedDate != null
                        ? formatIndonesianDate(_selectedDate!)
                        : 'Pilih tanggal layanan',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in timeSlots)
                      ChoiceChip(
                        label: Text(slot),
                        selected: _selectedSlot == slot,
                        selectedColor: mitraMint,
                        onSelected: _saving
                            ? null
                            : (_) => setState(() {
                                _selectedSlot = slot;
                                _selectedDate ??= DateTime.now().add(
                                  const Duration(days: 1),
                                );
                                _syncSchedule();
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const ValueKey('customer_order_schedule'),
                  controller: _schedule,
                  enabled: !_saving,
                  maxLength: 100,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Ringkasan jadwal',
                    hintText: 'Contoh: Sabtu pukul 10.00',
                  ),
                  validator: (value) =>
                      value?.trim().isNotEmpty == true ? null : 'Isi jadwal.',
                ),
                const SizedBox(height: 12),
                Text(
                  '3. Alamat layanan & peta',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const ValueKey('customer_order_address'),
                  controller: _address,
                  enabled: !_saving,
                  maxLength: 240,
                  minLines: 2,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: 'Alamat layanan',
                    hintText: 'Nama jalan, nomor rumah, dan patokan',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value?.trim().isNotEmpty == true
                      ? null
                      : 'Isi alamat layanan.',
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _showMap = !_showMap),
                    icon: Icon(
                      _showMap
                          ? PhosphorIconsRegular.mapTrifold
                          : PhosphorIconsRegular.mapPin,
                      size: 18,
                    ),
                    label: Text(
                      _showMap
                          ? 'Sembunyikan peta OpenStreetMap'
                          : _latitude.isNotEmpty
                          ? 'Ubah pin peta ($_latitude, $_longitude)'
                          : 'Tandai titik di peta OpenStreetMap (opsional)',
                    ),
                  ),
                ),
                if (_showMap) ...[
                  OsmLocationPicker(
                    latitude: _latitude,
                    longitude: _longitude,
                    height: 210,
                    onSelected: (lat, lng) => setState(() {
                      _latitude = lat;
                      _longitude = lng;
                    }),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),
                Text(
                  '4. Metode pembayaran',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final method in paymentMethods)
                      ChoiceChip(
                        label: Text(method),
                        selected: _paymentMethod == method,
                        selectedColor: mitraMint,
                        onSelected: _saving
                            ? null
                            : (_) => _selectPaymentMethod(method),
                      ),
                  ],
                ),
                if (_paymentMethod == 'Transfer bank') ...[
                  const SizedBox(height: 8),
                  _bankDetailsPanel(context),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('customer_order_notes'),
                  controller: _notes,
                  enabled: !_saving,
                  maxLength: 200,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan untuk mitra (opsional)',
                    hintText: 'Contoh: fokus punggung, rumah pagar hitam',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: mitraPanel,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      const Text(
                        'Estimasi total',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        formatRupiah(_selectedService.price),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: mitraTealDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class CustomerOrderHistoryView extends StatefulWidget {
  const CustomerOrderHistoryView({
    super.key,
    required this.customer,
    required this.onChooseMitra,
    this.store,
  });

  final String customer;
  final VoidCallback onChooseMitra;
  final DemoOrderStore? store;

  @override
  State<CustomerOrderHistoryView> createState() =>
      _CustomerOrderHistoryViewState();
}

class _CustomerOrderHistoryViewState extends State<CustomerOrderHistoryView> {
  DemoOrderStore get _store => widget.store ?? DemoOrderStore.shared;
  late Future<void> _loading = _store.load();

  void _retry() => setState(() => _loading = _store.load());

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _loading,
    builder: (context, snapshot) => ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final orders =
            snapshot.connectionState == ConnectionState.done &&
                !snapshot.hasError
            ? _store.forCustomer(widget.customer)
            : const <DemoOrder>[];
        if (snapshot.connectionState != ConnectionState.done) {
          return const _OrderLoadingState();
        }
        if (snapshot.hasError) {
          return _OrderErrorState(onRetry: _retry);
        }
        if (orders.isEmpty) {
          return _OrderEmptyState(onChooseMitra: widget.onChooseMitra);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_store.isServer)
              OutlinedButton(
                onPressed: _retry,
                child: const Text('Muat ulang pesanan'),
              )
            else
              Text(
                'Status pesanan diperbarui saat Mitra merespons.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            const SizedBox(height: 16),
            for (final order in orders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CustomerOrderTile(
                  order: order,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => CustomerOrderDetailPage(
                        customer: widget.customer,
                        orderId: order.id,
                        store: _store,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class CustomerOrderDetailPage extends StatefulWidget {
  const CustomerOrderDetailPage({
    super.key,
    required this.customer,
    required this.orderId,
    this.store,
  });

  final String customer;
  final String orderId;
  final DemoOrderStore? store;

  @override
  State<CustomerOrderDetailPage> createState() =>
      _CustomerOrderDetailPageState();
}

class _CustomerOrderDetailPageState extends State<CustomerOrderDetailPage> {
  DemoOrderStore get _store => widget.store ?? DemoOrderStore.shared;
  late Future<void> _loading = _store.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _loading,
    builder: (context, snapshot) => ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final order =
            snapshot.connectionState == ConnectionState.done &&
                !snapshot.hasError
            ? _store
                  .forCustomer(widget.customer)
                  .where((item) => item.id == widget.orderId)
                  .firstOrNull
            : null;
        final title = switch (order?.status) {
          DemoOrderStatus.waiting => 'Pesanan terkirim',
          DemoOrderStatus.accepted => 'Pesanan diterima',
          DemoOrderStatus.completed ||
          DemoOrderStatus.rejected => 'Riwayat pesanan',
          _ => 'Detail pesanan',
        };
        return CustomerSurfacePage(
          title: title,
          footer: _store.isServer && order != null && !order.status.isFinal
              ? OutlinedButton(
                  onPressed: () => setState(() => _loading = _store.load()),
                  child: const Text('Perbarui status'),
                )
              : null,
          kicker: _store.isServer
              ? 'Pesanan · Server lokal'
              : 'Pesanan · Mode demo',
          children: [
            if (snapshot.connectionState != ConnectionState.done)
              const _OrderLoadingState()
            else if (snapshot.hasError)
              _OrderErrorState(
                onRetry: () => setState(() => _loading = _store.load()),
              )
            else if (order == null)
              const CustomerPanel(
                child: Text('Pesanan ini tidak tersedia untuk akun ini.'),
              )
            else ...[
              Semantics(
                key: const ValueKey('customer_order_status'),
                label: _statusDescription(order.status),
                liveRegion: true,
                excludeSemantics: true,
                child: Text(
                  _statusDescription(order.status),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 16),
              MitraStatusTransition(
                child: Align(
                  key: ValueKey(order.status),
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    label: Text('Status: ${order.status.label}'),
                    backgroundColor: _statusColor(order.status),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CustomerPanel(
                color: mitraPanel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomerSummaryRow(label: 'ID pesanan', value: order.id),
                    CustomerSummaryRow(label: 'Mitra', value: order.mitraName),
                    CustomerSummaryRow(
                      label: 'Layanan',
                      value:
                          '${order.serviceName} · ${order.durationMinutes} menit',
                    ),
                    CustomerSummaryRow(
                      label: 'Total harga',
                      value: formatRupiah(order.price),
                    ),
                    CustomerSummaryRow(
                      label: 'Pembayaran',
                      value: '${order.paymentMethod} (${order.paymentStatus})',
                    ),
                    CustomerSummaryRow(label: 'Jadwal', value: order.schedule),
                    CustomerSummaryRow(
                      label: 'Alamat layanan',
                      value: order.address,
                    ),
                    if (order.hasCoordinates)
                      CustomerSummaryRow(
                        label: 'Pin peta (OSM)',
                        value: '${order.latitude}, ${order.longitude}',
                      ),
                    if (order.notes.isNotEmpty)
                      CustomerSummaryRow(label: 'Catatan', value: order.notes),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _CustomerOrderTile extends StatelessWidget {
  const _CustomerOrderTile({required this.order, required this.onTap});

  final DemoOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label:
        'Pesanan ${order.id}, status ${order.status.label}, ${order.schedule}',
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC4D5D1), width: 1),
        boxShadow: [
          BoxShadow(
            color: mitraTealDark.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.mitraName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${order.serviceName} · ${order.durationMinutes} mnt',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      avatar: Icon(
                        switch (order.status) {
                          DemoOrderStatus.waiting => PhosphorIconsRegular.clock,
                          DemoOrderStatus.accepted =>
                            PhosphorIconsRegular.checkCircle,
                          DemoOrderStatus.completed =>
                            PhosphorIconsFill.sealCheck,
                          DemoOrderStatus.rejected =>
                            PhosphorIconsRegular.xCircle,
                        },
                        size: 16,
                        color: switch (order.status) {
                          DemoOrderStatus.waiting => const Color(0xFF7C2D12),
                          DemoOrderStatus.rejected => const Color(0xFF410002),
                          _ => mitraTealDark,
                        },
                      ),
                      label: Text(order.status.label),
                      backgroundColor: _statusColor(order.status),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      PhosphorIconsRegular.calendarBlank,
                      size: 15,
                      color: mitraMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(order.schedule)),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatRupiah(order.price),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: mitraTealDark,
                      ),
                    ),
                    Text(
                      '· ${order.paymentMethod} (${order.paymentStatus})',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(_statusDescription(order.status)),
                const Divider(height: 20, color: Color(0xFFD5E4E1)),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'ID ${order.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: mitraMuted),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Lihat detail',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: mitraTeal,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      PhosphorIconsRegular.caretRight,
                      size: 16,
                      color: mitraTeal,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _OrderLoadingState extends StatelessWidget {
  const _OrderLoadingState();

  @override
  Widget build(BuildContext context) => CustomerPanel(
    child: Semantics(
      liveRegion: true,
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Expanded(child: Text('Memuat pesanan…')),
        ],
      ),
    ),
  );
}

class _OrderErrorState extends StatelessWidget {
  const _OrderErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => CustomerPanel(
    color: const Color(0xFFFFDAD6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: const Text(
            'Riwayat pesanan belum dapat dimuat. Silakan coba lagi.',
            style: TextStyle(color: Color(0xFF410002)),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}

class _OrderEmptyState extends StatelessWidget {
  const _OrderEmptyState({required this.onChooseMitra});

  final VoidCallback onChooseMitra;

  @override
  Widget build(BuildContext context) => CustomerPanel(
    color: mitraPanel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Belum ada pesanan',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text('Pesanan yang selesai atau ditolak akan muncul di sini.'),
        const SizedBox(height: 16),
        FilledButton.tonal(
          onPressed: onChooseMitra,
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Pilih mitra'),
        ),
      ],
    ),
  );
}

String _statusDescription(DemoOrderStatus status) => switch (status) {
  DemoOrderStatus.waiting => 'Mitra belum menanggapi pesananmu.',
  DemoOrderStatus.accepted => 'Mitra sudah menerima jadwalmu.',
  DemoOrderStatus.completed => 'Pesanan ini sudah selesai.',
  DemoOrderStatus.rejected =>
    'Mitra menolak pesanan ini. Kamu bisa memilih mitra lagi.',
};

Color _statusColor(DemoOrderStatus status) => switch (status) {
  DemoOrderStatus.waiting => const Color(0xFFFFEDD5),
  DemoOrderStatus.rejected => const Color(0xFFFFDAD6),
  _ => mitraMint,
};
