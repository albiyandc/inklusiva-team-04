import 'package:flutter/material.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';
import 'customer_surface_page.dart';

class CustomerLocalLocationPage extends StatefulWidget {
  const CustomerLocalLocationPage({super.key, required this.initialAddress});

  final String initialAddress;

  @override
  State<CustomerLocalLocationPage> createState() =>
      _CustomerLocalLocationPageState();
}

class _CustomerLocalLocationPageState extends State<CustomerLocalLocationPage> {
  final _formKey = GlobalKey<FormState>();
  late final _address = TextEditingController(text: widget.initialAddress);

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop<String>(_address.text.trim());
  }

  @override
  Widget build(BuildContext context) => CustomerSurfacePage(
    title: 'Perbarui lokasi',
    kicker: 'Pelanggan · Mode demo',
    footer: FilledButton(
      key: const ValueKey('customer_local_location_save_button'),
      onPressed: _save,
      style: mitraPill(mitraTeal, Colors.white),
      child: const Text('Simpan alamat'),
    ),
    children: [
      const Text(
        'Alamat ini digunakan sebagai isian awal saat membuat pesanan demo.',
      ),
      const SizedBox(height: 16),
      Form(
        key: _formKey,
        child: TextFormField(
          key: const ValueKey('customer_local_location_address'),
          controller: _address,
          maxLength: 240,
          minLines: 3,
          maxLines: 6,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            labelText: 'Alamat layanan',
            hintText: 'Nama jalan, nomor rumah, dan patokan',
            alignLabelWithHint: true,
          ),
          validator: (value) =>
              value?.trim().isNotEmpty == true ? null : 'Isi alamat layanan.',
        ),
      ),
    ],
  );
}
