import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'api_service.dart';

// ---------- Renkler ----------
const kGreen = Color(0xFF8DB36F);
const kGreenLight = Color(0xFFDCEBD1);
const kNavy = Color(0xFF2F4858);

// Haritanın ilk açılış konumu (Kocasinan, Kayseri - yaklaşık)
const kDefaultCenter = LatLng(38.7225, 35.4870);

// ---------- Veri modeli ----------
class ProblemType {
  final String title;
  final IconData icon;
  const ProblemType(this.title, this.icon);
}

const problemTypes = [
  ProblemType('Street Light\nMalfunction', Icons.lightbulb_outline),
  ProblemType('Water Leak\n(burst pipe)', Icons.water_drop_outlined),
  ProblemType('Road\nDamage', Icons.add_road),
  ProblemType('Sidewalk\nIssue', Icons.directions_walk),
];

// ======================================================
// 1) ANA EKRAN
// ======================================================
class CityCareHomeScreen extends StatelessWidget {
  const CityCareHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.location_on_outlined, size: 120, color: kNavy),
                const Positioned(
                  top: 30,
                  child: Icon(Icons.location_city, size: 40, color: kNavy),
                ),
                Positioned(
                  right: 0,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: kGreen,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, size: 20, color: kNavy),
                  ),
                ),
              ],
            ),
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
                children: [
                  TextSpan(
                    text: 'City',
                    style: TextStyle(color: kNavy),
                  ),
                  TextSpan(
                    text: 'Care',
                    style: TextStyle(color: kGreen),
                  ),
                ],
              ),
            ),
            Container(height: 3, width: 150, color: kGreen),
            const SizedBox(height: 16),
            const Text(
              "Let's improve\nlife together in Kocasinan.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: kNavy),
            ),
            const SizedBox(height: 16),
            const PointsCard(),
            const Spacer(),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _OutlinedButton(
                    icon: Icons.add,
                    label: 'Report a problem',
                    borderColor: kGreen,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChooseProblemScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _OutlinedButton(
                    icon: Icons.format_list_bulleted,
                    label: 'Notifications',
                    borderColor: kNavy,
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const Spacer(),
            const Divider(thickness: 2, color: kNavy, height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  _NavIcon(Icons.home_outlined),
                  _NavIcon(Icons.notifications_none),
                  _NavIcon(Icons.person_outline),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlinedButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color borderColor;
  final VoidCallback onTap;
  const _OutlinedButton({
    required this.icon,
    required this.label,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: kNavy),
        label: Text(label, style: const TextStyle(color: kNavy, fontSize: 16)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borderColor, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  const _NavIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 44,
      decoration: BoxDecoration(
        border: Border.all(color: kNavy, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: kNavy),
    );
  }
}

// ======================================================
// 2) SORUN SEÇME EKRANI
// ======================================================
class ChooseProblemScreen extends StatefulWidget {
  const ChooseProblemScreen({super.key});

  @override
  State<ChooseProblemScreen> createState() => _ChooseProblemScreenState();
}

class _ChooseProblemScreenState extends State<ChooseProblemScreen> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: kNavy),
        title: const _TitleChip('Choose a problem'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Expanded(
              child: GridView.builder(
                itemCount: problemTypes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (_, i) {
                  final p = problemTypes[i];
                  final isSel = selected == i;
                  return GestureDetector(
                    onTap: () => setState(() => selected = i),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSel ? kGreen : Colors.white,
                        border: Border.all(color: kNavy, width: 1.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(p.icon, size: 48, color: kNavy),
                                const SizedBox(height: 8),
                                Text(
                                  p.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: kNavy,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSel)
                            const Positioned(
                              top: 6,
                              right: 6,
                              child: Icon(
                                Icons.check_circle_outline,
                                color: kNavy,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            _GreenButton(
              label: 'Continue  →',
              onTap: selected == null
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LocationPhotoScreen(
                          problem: problemTypes[selected!],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// 3) KONUM VE FOTOĞRAF EKRANI (gerçek harita)
// ======================================================
class LocationPhotoScreen extends StatefulWidget {
  final ProblemType problem;
  const LocationPhotoScreen({super.key, required this.problem});

  @override
  State<LocationPhotoScreen> createState() => _LocationPhotoScreenState();
}

class _LocationPhotoScreenState extends State<LocationPhotoScreen> {
  final _descController = TextEditingController();
  final _mapController = MapController();
  final _picker = ImagePicker();

  LatLng? _selected; // işaretlenen konum
  XFile? _photo;
  bool _locating = false;
  bool _sending = false;

  @override
  void dispose() {
    _descController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // GPS ile mevcut konumu bul
  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        _toast('Please turn on location services.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _toast('Location permission denied.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final point = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() => _selected = point);
      _mapController.move(point, 17);
    } catch (e) {
      _toast('Could not get location.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // Kamera / galeri seç
  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: kNavy),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: kNavy),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file != null && mounted) setState(() => _photo = file);
    } catch (e) {
      _toast('Could not open camera/gallery.');
    }
  }

  Future<void> _send() async {
    if (_selected == null) {
      _toast('Please select a location on the map.');
      return;
    }
    setState(() => _sending = true);
    try {
      final result = await ApiService.submitReport(
        problem: widget.problem.title.replaceAll('\n', ' '),
        lat: _selected!.latitude,
        lng: _selected!.longitude,
        description: _descController.text,
        hasPhoto: _photo != null,
      );
      if (!mounted) return;
      _toast(result.message);
      if (result.ok) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      _toast('Could not reach the server. Is n8n running?');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: kNavy),
        title: const _TitleChip('Location and Photo'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tap the map to mark the location of the issue.',
              style: TextStyle(color: kNavy, fontSize: 15),
            ),
            const SizedBox(height: 14),

            // ---------- HARİTA ----------
            Container(
              height: 280,
              decoration: BoxDecoration(
                border: Border.all(color: kNavy, width: 1.5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: kDefaultCenter,
                        initialZoom: 14,
                        onTap: (tapPosition, point) =>
                            setState(() => _selected = point),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.citycare.city_care',
                        ),
                        if (_selected != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _selected!,
                                width: 48,
                                height: 48,
                                alignment: Alignment.topCenter,
                                child: const Icon(
                                  Icons.location_on,
                                  size: 48,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        const RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution(
                              '© OpenStreetMap contributors',
                            ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: FloatingActionButton.small(
                        heroTag: 'myLocation',
                        backgroundColor: Colors.white,
                        onPressed: _locating ? null : _useMyLocation,
                        child: _locating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location, color: kNavy),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _selected == null
                  ? 'No location selected'
                  : 'Selected: ${_selected!.latitude.toStringAsFixed(5)}, '
                        '${_selected!.longitude.toStringAsFixed(5)}',
              style: const TextStyle(color: kNavy, fontSize: 12),
            ),
            const SizedBox(height: 14),

            // ---------- FOTOĞRAF ----------
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.camera_alt_outlined, color: kNavy),
                label: Text(
                  _photo == null ? 'Add a photo' : 'Change photo',
                  style: const TextStyle(color: kNavy),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: kNavy, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (_photo != null) ...[
              const SizedBox(height: 10),
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_photo!.path),
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: GestureDetector(
                      onTap: () => setState(() => _photo = null),
                      child: const CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.close, size: 18, color: kNavy),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),

            // ---------- AÇIKLAMA ----------
            const Text(
              'Description (optional)',
              style: TextStyle(color: kNavy, fontSize: 14),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Write a brief description about problem',
                hintStyle: const TextStyle(fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kNavy),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kNavy, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _GreenButton(label: 'Send  ✓', onTap: _sending ? null : _send),
          ],
        ),
      ),
    );
  }
}

// ---------- Ortak widget'lar ----------
class _TitleChip extends StatelessWidget {
  final String text;
  const _TitleChip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: kNavy, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: kNavy,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _GreenButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _GreenButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: kGreen,
          disabledBackgroundColor: kGreenLight,
          foregroundColor: kNavy,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(label, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}
