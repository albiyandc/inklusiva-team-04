import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';

class ServiceOption {
  const ServiceOption({
    required this.name,
    required this.durationMinutes,
    required this.price,
  });

  factory ServiceOption.fromJson(Map<String, dynamic> json) => ServiceOption(
    name: (json['name']?.toString().trim().isNotEmpty == true)
        ? json['name'].toString().trim()
        : 'Pijat seluruh tubuh',
    durationMinutes: _asInt(json['durationMinutes'], fallback: 60),
    price: _asInt(json['price'], fallback: 75000),
  );

  final String name;
  final int durationMinutes;
  final int price;

  Map<String, dynamic> toJson() => {
    'name': name,
    'durationMinutes': durationMinutes,
    'price': price,
  };

  ServiceOption copyWith({String? name, int? durationMinutes, int? price}) =>
      ServiceOption(
        name: name ?? this.name,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        price: price ?? this.price,
      );

  static int _asInt(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }
}

const defaultServiceOptions = <ServiceOption>[
  ServiceOption(
    name: 'Pijat seluruh tubuh',
    durationMinutes: 60,
    price: 75000,
  ),
  ServiceOption(
    name: 'Pijat refleksi kaki',
    durationMinutes: 45,
    price: 55000,
  ),
  ServiceOption(
    name: 'Pijat punggung & bahu',
    durationMinutes: 90,
    price: 110000,
  ),
];

const paymentMethods = <String>[
  'Tunai di tempat',
  'Transfer bank',
  'QRIS',
];

const timeSlots = <String>[
  '09.00',
  '10.00',
  '13.00',
  '15.00',
  '17.00',
  '19.00',
];

String formatRupiah(num amount) {
  final value = amount.round().abs().toString();
  final groups = <String>[];
  for (var end = value.length; end > 0; end -= 3) {
    final start = (end - 3).clamp(0, value.length);
    groups.insert(0, value.substring(start, end));
  }
  final prefix = amount < 0 ? '-Rp' : 'Rp';
  return '$prefix${groups.join('.')}';
}

Uint8List? decodeDataImage(String source) {
  final trimmed = source.trim();
  if (!trimmed.startsWith('data:image/')) return null;
  final comma = trimmed.indexOf(',');
  if (comma < 0) return null;
  try {
    return base64Decode(trimmed.substring(comma + 1));
  } catch (_) {
    return null;
  }
}

String formatIndonesianDate(DateTime date) {
  const days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

class MitraAvatar extends StatelessWidget {
  const MitraAvatar({
    super.key,
    required this.name,
    this.photoUrl = '',
    this.size = 56,
    this.verified = false,
  });

  final String name;
  final String photoUrl;
  final double size;
  final bool verified;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = photoUrl.trim();
    final bytes = decodeDataImage(trimmed);
    Widget inner;
    if (bytes != null) {
      inner = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      inner = Image.network(
        trimmed,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else {
      inner = _fallback();
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: mitraTeal.withValues(alpha: 0.25),
                width: 2,
              ),
              color: mitraMint,
            ),
            clipBehavior: Clip.antiAlias,
            child: inner,
          ),
          if (verified)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  PhosphorIconsFill.sealCheck,
                  size: 16,
                  color: mitraTeal,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fallback() => Container(
    width: size,
    height: size,
    color: mitraMint,
    alignment: Alignment.center,
    child: Text(
      _initials,
      style: TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontWeight: FontWeight.w700,
        fontSize: size * 0.34,
        color: mitraTealDark,
      ),
    ),
  );
}
