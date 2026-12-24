import 'package:flutter/material.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import '../mitra/motion/mitra_motion.dart';
import 'demo_order_store.dart';

class OrderScaffold extends StatelessWidget {
  const OrderScaffold({
    super.key,
    required this.title,
    required this.children,
    this.kicker,
    this.footer,
  });

  final String title;
  final List<Widget> children;
  final String? kicker;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => MitraSurfacePage(
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 19),
        if (ModalRoute.of(context)?.canPop ?? false) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
              message: MaterialLocalizations.of(context).backButtonTooltip,
              excludeFromSemantics: true,
              child: FilledButton.tonalIcon(
                onPressed: () => Navigator.maybePop(context),
                style: mitraPill(mitraTonal, mitraTealDark, height: 44),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Kembali'),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        MitraTitle(title),
        if (kicker case final label?)
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: mitraTeal),
          ),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
    footer: footer ?? const SizedBox.shrink(),
  );
}

class DemoMitraEmptyPage extends StatelessWidget {
  const DemoMitraEmptyPage({super.key, this.history = false});

  final bool history;

  @override
  Widget build(BuildContext context) => OrderScaffold(
    title: history ? 'Belum ada riwayat' : 'Belum ada pesanan masuk',
    kicker: history ? 'Riwayat · Mode demo' : 'Pesanan · Mode demo',
    footer: FilledButton(
      onPressed: () => Navigator.maybePop(context),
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
          child: const Icon(Icons.receipt_long_outlined, color: mitraTealDark),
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
  });

  final String account;
  final bool mitra;
  final bool history;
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
        if (ready && widget.mitra && orders.isEmpty) {
          return DemoMitraEmptyPage(history: widget.history);
        }
        return OrderScaffold(
          title: widget.history
              ? 'Riwayat pesanan'
              : widget.mitra
              ? 'Pesanan masuk'
              : 'Pesanan saya',
          kicker: widget.history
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
              const Text(
                'Belum ada pesanan. Pilih mitra untuk membuat pesanan demo.',
              )
            else
              for (final order in orders)
                Padding(
                  key: ValueKey(order.id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: () => openOrderPage(
                      context,
                      _OrderDetail(
                        store: _store,
                        id: order.id,
                        account: widget.account,
                        mitra: widget.mitra,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      backgroundColor: Colors.white,
                      foregroundColor: mitraTealDark,
                      padding: const EdgeInsets.all(16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pijat seluruh tubuh · ${order.status.label}'),
                        const SizedBox(height: 4),
                        Text(
                          order.schedule,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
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
        kicker: 'Pesanan · Mode demo',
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
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (name, value) in [
            ('Nomor pesanan', order.id),
            ('Mitra', order.mitraName),
            ('Jadwal', order.schedule),
            ('Alamat layanan', order.address),
            ('Rincian pesanan', 'Pijat seluruh tubuh · 60 menit'),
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
