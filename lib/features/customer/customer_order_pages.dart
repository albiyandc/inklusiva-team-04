import 'package:flutter/material.dart';

import '../demo_orders/demo_order_store.dart';
import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import 'customer_surface_page.dart';

class CustomerOrderFlowPage extends StatefulWidget {
  const CustomerOrderFlowPage({
    super.key,
    required this.customer,
    required this.mitra,
    required this.mitraName,
    this.initialAddress = '',
    this.store,
  });

  final String customer;
  final String mitra;
  final String mitraName;
  final String initialAddress;
  final DemoOrderStore? store;

  @override
  State<CustomerOrderFlowPage> createState() => _CustomerOrderFlowPageState();
}

class _CustomerOrderFlowPageState extends State<CustomerOrderFlowPage> {
  final _formKey = GlobalKey<FormState>();
  late final _schedule = TextEditingController();
  late final _address = TextEditingController(text: widget.initialAddress);
  bool _reviewing = false;
  bool _saving = false;
  String? _sendError;

  DemoOrderStore get _store => widget.store ?? DemoOrderStore.shared;

  @override
  void dispose() {
    _schedule.dispose();
    _address.dispose();
    super.dispose();
  }

  void _reviewOrder() {
    FocusManager.instance.primaryFocus?.unfocus();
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

  @override
  Widget build(BuildContext context) => CustomerSurfacePage(
    title: _reviewing ? 'Tinjau pesanan' : 'Isi detail pesanan',
    kicker: 'Pesanan · Mode demo',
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
      onPressed: _saving ? null : (_reviewing ? _sendOrder : _reviewOrder),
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
              CustomerSummaryRow(label: 'Mitra', value: widget.mitraName),
              CustomerSummaryRow(label: 'Jadwal', value: _schedule.text.trim()),
              CustomerSummaryRow(
                label: 'Alamat layanan',
                value: _address.text.trim(),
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
        Text(
          'Pilih waktu layanan dan tulis alamat tempat mitra datang.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const ValueKey('customer_order_schedule'),
                controller: _schedule,
                enabled: !_saving,
                maxLength: 100,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Jadwal',
                  hintText: 'Contoh: Sabtu pukul 10.00',
                ),
                validator: (value) =>
                    value?.trim().isNotEmpty == true ? null : 'Isi jadwal.',
              ),
              const SizedBox(height: 12),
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
            ],
          ),
        ),
      ],
    ],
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
          kicker: 'Pesanan · Mode demo',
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
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  label: Text('Status: ${order.status.label}'),
                  backgroundColor: _statusColor(order.status),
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
                    CustomerSummaryRow(label: 'Jadwal', value: order.schedule),
                    CustomerSummaryRow(
                      label: 'Alamat layanan',
                      value: order.address,
                    ),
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
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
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
                      order.mitraName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(order.status.label),
                    backgroundColor: _statusColor(order.status),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(order.schedule),
              const SizedBox(height: 4),
              Text(
                'ID ${order.id}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(_statusDescription(order.status)),
            ],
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
            'Riwayat pesanan belum dapat dimuat. Coba lagi untuk membaca penyimpanan demo.',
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
