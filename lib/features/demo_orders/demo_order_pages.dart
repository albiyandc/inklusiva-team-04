import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import '../mitra/motion/mitra_motion.dart';
import '../shared/service_catalog.dart';
import 'demo_order_store.dart';
import '../customer/customer_surface_page.dart';

typedef OrderScaffold = AccountSurfacePage;

class DemoMitraEmptyPage extends StatelessWidget {
  const DemoMitraEmptyPage({super.key, this.history = false, this.onBack});
  final VoidCallback? onBack;

  final bool history;

  @override
  Widget build(BuildContext context) => OrderScaffold(
    onBack: onBack,
    title: history ? 'Belum ada riwayat' : 'Belum ada pesanan masuk',
    kicker: history ? 'Riwayat · Mode demo' : 'Pesanan · Mode demo',
    footer: FilledButton(
      onPressed: onBack ?? () => Navigator.maybePop(context),
      style: mitraPill(mitraTeal, Colors.white),
      child: const Text('Ke beranda Mitra'),
    ),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: mitraMint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(PhosphorIconsRegular.receipt, color: mitraTealDark),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        history
            ? 'Pesanan selesai dan ditolak akan muncul di sini.'
            : 'Pesanan baru dari akun Pelanggan akan muncul di sini.',
      ),
    ],
  );
}

void openOrderPage(BuildContext context, Widget page) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Theme(data: mitraTheme(), child: page),
    ),
  );
}

const demoNotice = Padding(
  padding: EdgeInsets.only(bottom: 16),
  child: Text('Mode demo · Data pesanan contoh'),
);

class DemoOrderList extends StatefulWidget {
  const DemoOrderList({
    super.key,
    required this.account,
    this.mitra = false,
    this.history = false,
    this.store,
    this.onBack,
  });

  final String account;
  final bool mitra;
  final bool history;
  final VoidCallback? onBack;
  final DemoOrderStore? store;

  @override
  State<DemoOrderList> createState() => _DemoOrderListState();
}

class _DemoOrderListState extends State<DemoOrderList> {
  DemoOrderStore get _store => widget.store ?? DemoOrderStore.shared;
  late Future<void> _load = _store.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _load,
    builder: (context, snapshot) => ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final ready =
            snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError;
        final orders = ready
            ? (widget.mitra
                      ? _store.forMitra(widget.account)
                      : _store.forCustomer(widget.account))
                  .where(
                    (order) =>
                        !widget.mitra || order.status.isFinal == widget.history,
                  )
                  .toList()
            : <DemoOrder>[];
        if (ready && widget.mitra && orders.isEmpty && !_store.isServer) {
          return DemoMitraEmptyPage(
            history: widget.history,
            onBack: widget.onBack,
          );
        }
        return OrderScaffold(
          onBack: widget.onBack,
          title: widget.history
              ? 'Riwayat pesanan'
              : widget.mitra
              ? 'Pesanan masuk'
              : 'Pesanan saya',
          kicker: _store.isServer
              ? 'Server lokal'
              : widget.history
              ? 'Riwayat · Mode demo'
              : 'Pesanan · Mode demo',
          children: [
            if (snapshot.connectionState != ConnectionState.done)
              Semantics(liveRegion: true, child: const Text('Memuat pesanan…'))
            else if (snapshot.hasError) ...[
              Semantics(
                liveRegion: true,
                child: const Text('Pesanan belum dapat dimuat.'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => setState(() => _load = _store.load()),
                child: const Text('Coba lagi'),
              ),
            ] else if (orders.isEmpty)
              Text(
                _store.isServer
                    ? 'Belum ada pesanan.'
                    : 'Belum ada pesanan. Pilih mitra untuk membuat pesanan demo.',
              )
            else
              for (final order in orders)
                Padding(
                  key: ValueKey(order.id),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFC4D5D1),
                        width: 1,
                      ),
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
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => openOrderPage(
                          context,
                          _OrderDetail(
                            store: _store,
                            id: order.id,
                            account: widget.account,
                            mitra: widget.mitra,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      order.serviceName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            color: mitraInk,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: switch (order.status) {
                                        DemoOrderStatus.waiting => const Color(
                                          0xFFFFEDD5,
                                        ),
                                        DemoOrderStatus.rejected => const Color(
                                          0xFFFFDAD6,
                                        ),
                                        _ => mitraMint,
                                      },
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          switch (order.status) {
                                            DemoOrderStatus.waiting =>
                                              PhosphorIconsRegular.clock,
                                            DemoOrderStatus.accepted =>
                                              PhosphorIconsRegular.checkCircle,
                                            DemoOrderStatus.completed =>
                                              PhosphorIconsFill.sealCheck,
                                            DemoOrderStatus.rejected =>
                                              PhosphorIconsRegular.xCircle,
                                          },
                                          size: 14,
                                          color: switch (order.status) {
                                            DemoOrderStatus.waiting =>
                                              const Color(0xFF7C2D12),
                                            DemoOrderStatus.rejected =>
                                              const Color(0xFF410002),
                                            _ => mitraTealDark,
                                          },
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          order.status.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: switch (order.status) {
                                              DemoOrderStatus.waiting =>
                                                const Color(0xFF7C2D12),
                                              DemoOrderStatus.rejected =>
                                                const Color(0xFF410002),
                                              _ => mitraTealDark,
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    PhosphorIconsRegular.calendarBlank,
                                    size: 15,
                                    color: mitraMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      order.schedule,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: mitraInk),
                                    ),
                                  ),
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
                                    '· ${order.durationMinutes} mnt',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  Text(
                                    '· ${order.paymentMethod}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 22,
                                color: Color(0xFFD5E4E1),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.mitra &&
                                              order.status ==
                                                  DemoOrderStatus.waiting
                                          ? 'Lihat detail & tanggapi'
                                          : 'Lihat detail',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: mitraTeal,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    PhosphorIconsRegular.caretRight,
                                    size: 18,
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
                ),
          ],
        );
      },
    ),
  );
}

class _OrderDetail extends StatefulWidget {
  const _OrderDetail({
    required this.store,
    required this.id,
    required this.account,
    required this.mitra,
  });

  final DemoOrderStore store;
  final String id;
  final String account;
  final bool mitra;

  @override
  State<_OrderDetail> createState() => _OrderDetailState();
}

class _OrderDetailState extends State<_OrderDetail> {
  bool _saving = false;
  String? _error;

  Future<void> _transition(DemoOrderStatus status) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.transition(widget.id, widget.account, status);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Status belum dapat disimpan. Periksa pesanan dan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _markPaid() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.markPaid(widget.id, widget.account);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Status pembayaran belum dapat disimpan.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final orders = widget.mitra
          ? widget.store.forMitra(widget.account)
          : widget.store.forCustomer(widget.account);
      final order = orders.where((order) => order.id == widget.id).firstOrNull;
      return OrderScaffold(
        title: widget.mitra
            ? switch (order?.status) {
                DemoOrderStatus.waiting => 'Pesanan masuk',
                DemoOrderStatus.accepted => 'Pesanan diterima',
                DemoOrderStatus.completed ||
                DemoOrderStatus.rejected => 'Riwayat pesanan',
                _ => 'Detail pesanan',
              }
            : 'Detail pesanan',
        kicker: widget.store.isServer
            ? 'Pesanan · Server lokal'
            : 'Pesanan · Mode demo',
        footer: widget.mitra && order?.status == DemoOrderStatus.accepted
            ? FilledButton(
                onPressed: _saving
                    ? null
                    : () => _transition(DemoOrderStatus.completed),
                style: mitraPill(mitraTeal, Colors.white),
                child: const Text('Tandai selesai'),
              )
            : null,
        children: [
          if (order == null)
            const Text('Pesanan ini sudah tidak tersedia.')
          else ...[
            Semantics(
              liveRegion: true,
              label: 'Status pesanan: ${order.status.label}',
              excludeSemantics: true,
              child: MitraStatusTransition(
                child: Align(
                  key: ValueKey(order.status),
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    label: Text(order.status.label),
                    backgroundColor: switch (order.status) {
                      DemoOrderStatus.waiting => const Color(0xFFFFEDD5),
                      DemoOrderStatus.rejected => const Color(0xFFFFDAD6),
                      _ => const Color(0xFFA7F3D0),
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _OrderSummary(order: order),
            const SizedBox(height: 20),
            if (_error != null)
              Semantics(liveRegion: true, child: Text(_error!)),
            if (_saving)
              Semantics(
                liveRegion: true,
                child: const Text('Menyimpan perubahan…'),
              ),
            if (widget.mitra && order.status == DemoOrderStatus.waiting) ...[
              FilledButton(
                onPressed: _saving
                    ? null
                    : () => _transition(DemoOrderStatus.accepted),
                style: mitraPill(mitraTeal, Colors.white),
                child: const Text('Terima pesanan'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _saving
                    ? null
                    : () => _transition(DemoOrderStatus.rejected),
                style: mitraPill(
                  const Color(0xFFFFDAD6),
                  const Color(0xFF410002),
                ),
                child: const Text('Tolak pesanan'),
              ),
            ],
            if (widget.mitra &&
                order.status != DemoOrderStatus.rejected &&
                order.paymentStatus != 'Lunas') ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _saving ? null : _markPaid,
                icon: const Icon(PhosphorIconsRegular.checkCircle, size: 18),
                label: const Text('Tandai pembayaran lunas'),
              ),
            ],
          ],
        ],
      );
    },
  );
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.order});

  final DemoOrder order;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: mitraPanel,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (name, value) in [
            ('Nomor pesanan', order.id),
            ('Mitra', order.mitraName),
            (
              'Layanan',
              '${order.serviceName} · ${order.durationMinutes} menit',
            ),
            ('Total harga', formatRupiah(order.price)),
            ('Pembayaran', '${order.paymentMethod} (${order.paymentStatus})'),
            ('Jadwal', order.schedule),
            ('Alamat layanan', order.address),
            if (order.hasCoordinates)
              ('Pin peta (OSM)', '${order.latitude}, ${order.longitude}'),
            if (order.notes.isNotEmpty) ('Catatan', order.notes),
          ]) ...[
            Text(name, style: Theme.of(context).textTheme.labelLarge),
            Text(value, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 8),
          ],
        ],
      ),
    ),
  );
}

class DemoOrderForm extends StatefulWidget {
  const DemoOrderForm({
    super.key,
    required this.customer,
    required this.mitra,
    required this.mitraName,
  });

  final String customer;
  final String mitra;
  final String mitraName;

  @override
  State<DemoOrderForm> createState() => _DemoOrderFormState();
}

class _DemoOrderFormState extends State<DemoOrderForm> {
  final _form = GlobalKey<FormState>();
  final _schedule = TextEditingController();
  final _address = TextEditingController();
  bool _review = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _schedule.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final store = DemoOrderStore.shared;
      await store.load();
      await store.create(
        customer: widget.customer,
        mitra: widget.mitra,
        mitraName: widget.mitraName,
        schedule: _schedule.text.trim(),
        address: _address.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => Theme(
            data: mitraTheme(),
            child: DemoOrderList(account: widget.customer),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Pesanan belum terkirim. Coba kirim lagi.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => OrderScaffold(
    title: _review ? 'Tinjau pesanan' : 'Isi detail pesanan',
    children: [
      demoNotice,
      Text(widget.mitraName, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      if (_review) ...[
        _OrderSummary(
          order: DemoOrder(
            id: 'Dibuat saat dikirim',
            customer: widget.customer,
            mitra: widget.mitra,
            mitraName: widget.mitraName,
            schedule: _schedule.text.trim(),
            address: _address.text.trim(),
            status: DemoOrderStatus.waiting,
          ),
        ),
        const SizedBox(height: 12),
        if (_error != null) Semantics(liveRegion: true, child: Text(_error!)),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Mengirim…' : 'Kirim pesanan'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _saving ? null : () => setState(() => _review = false),
          child: const Text('Ubah detail'),
        ),
      ] else
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Gunakan jadwal dan alamat contoh untuk simulasi.'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _schedule,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Jadwal contoh',
                  hintText: 'Sabtu, pukul 10.00',
                ),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Isi jadwal contoh.' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _address,
                maxLength: 180,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Alamat contoh',
                  hintText: 'Jalan Contoh No. 10',
                ),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Isi alamat contoh.' : null,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    setState(() => _review = true);
                  }
                },
                child: const Text('Tinjau pesanan'),
              ),
            ],
          ),
        ),
    ],
  );
}
