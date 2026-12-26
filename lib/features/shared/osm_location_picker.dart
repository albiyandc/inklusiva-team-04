import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../mitra/mitra_surface_page.dart';
import '../mitra/mitra_theme.dart';

const defaultJakartaPoint = LatLng(-6.200000, 106.816666);

class OsmLocationPicker extends StatefulWidget {
  const OsmLocationPicker({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onSelected,
    this.height = 240,
  });

  final String latitude;
  final String longitude;
  final void Function(String latitude, String longitude) onSelected;
  final double height;

  @override
  State<OsmLocationPicker> createState() => _OsmLocationPickerState();
}

class _OsmLocationPickerState extends State<OsmLocationPicker> {
  final _mapController = MapController();
  double _zoom = 13;

  LatLng? get _currentPoint {
    final lat = double.tryParse(widget.latitude.trim());
    final lng = double.tryParse(widget.longitude.trim());
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  void _pick(LatLng point) {
    widget.onSelected(
      point.latitude.toStringAsFixed(6),
      point.longitude.toStringAsFixed(6),
    );
  }

  void _zoomBy(double delta) {
    final next = (_zoom + delta).clamp(4.0, 18.0);
    setState(() => _zoom = next);
    _mapController.move(_currentPoint ?? defaultJakartaPoint, next);
  }

  void _useJakarta() {
    setState(() => _zoom = 14);
    _pick(defaultJakartaPoint);
    _mapController.move(defaultJakartaPoint, 14);
  }

  @override
  Widget build(BuildContext context) {
    final pin = _currentPoint;
    final center = pin ?? defaultJakartaPoint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFC4D5D1), width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: _zoom,
                  onTap: (_, point) => _pick(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://{s}.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png',
                    subdomains: const ['a', 'b', 'c'],
                    userAgentPackageName: 'id.inklusiva.pijat_netra',
                  ),
                  if (pin != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: pin,
                          width: 44,
                          height: 44,
                          alignment: Alignment.topCenter,
                          child: const Icon(
                            PhosphorIconsFill.mapPin,
                            size: 40,
                            color: mitraTeal,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  children: [
                    _MapIconButton(
                      icon: PhosphorIconsRegular.plus,
                      tooltip: 'Perbesar peta',
                      onPressed: () => _zoomBy(1),
                    ),
                    const SizedBox(height: 6),
                    _MapIconButton(
                      icon: PhosphorIconsRegular.minus,
                      tooltip: 'Perkecil peta',
                      onPressed: () => _zoomBy(-1),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFC4D5D1)),
                  ),
                  child: Text(
                    pin != null
                        ? '${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}'
                        : 'Ketuk peta untuk menaruh pin',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: mitraInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('osm_dummy_jakarta_button'),
              onPressed: _useJakarta,
              icon: const Icon(PhosphorIconsRegular.mapPin, size: 16),
              label: const Text('Pakai contoh Jakarta'),
            ),
            if (pin != null)
              TextButton.icon(
                onPressed: () => widget.onSelected('', ''),
                icon: const Icon(PhosphorIconsRegular.x, size: 16),
                label: const Text('Hapus pin'),
              ),
          ],
        ),
      ],
    );
  }
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: const BorderSide(color: Color(0xFFC4D5D1)),
    ),
    child: IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 18, color: mitraTealDark),
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      padding: EdgeInsets.zero,
    ),
  );
}
