import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'more_screens.dart';

/// Alt menüdeki aktif sekme: 0 Home, 1 Nearby, 2 Track, 3 Profile
final ValueNotifier<int> shellTab = ValueNotifier<int>(0);

void showLivePushBanner(
  BuildContext context, {
  required String title,
  required String body,
  VoidCallback? onTrack,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: kNavy,
        margin: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            const Icon(Icons.notifications_active, color: kGreen, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        action: onTrack == null
            ? null
            : SnackBarAction(
                label: 'Track', textColor: kGreen, onPressed: onTrack),
      ),
    );
}

// ======================================================
// MAIN SHELL: Home | Nearby | Track | Profile
// ======================================================
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  @override
  void initState() {
    super.initState();
    CityCareStore.instance.startPolling();
  }

  @override
  void dispose() {
    CityCareStore.instance.stopPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: shellTab,
      builder: (_, index, __) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: IndexedStack(
              index: index,
              sizing: StackFit.expand,
              children: const [
                HomeTab(),
                NearbyScreen(),
                TrackScreen(),
                ProfileScreen(),
              ],
            ),
          ),
          bottomNavigationBar: _BottomBar(index: index),
        );
      },
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  const _BottomBar({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kNavy, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                  icon: Icons.home_outlined,
                  label: 'Home',
                  selected: index == 0,
                  onTap: () => shellTab.value = 0),
              _NavItem(
                  icon: Icons.location_on_outlined,
                  label: 'Nearby',
                  selected: index == 1,
                  onTap: () => shellTab.value = 1),
              ValueListenableBuilder<List<PushNotificationItem>>(
                valueListenable: CityCareStore.instance.notifications,
                builder: (_, items, __) => _NavItem(
                  icon: Icons.format_list_bulleted,
                  label: 'Track',
                  selected: index == 2,
                  badge: items.where((n) => n.unread).length,
                  onTap: () => shellTab.value = 2,
                ),
              ),
              _NavItem(
                  icon: Icons.person_outline,
                  label: 'Profile',
                  selected: index == 3,
                  onTap: () => shellTab.value = 3),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? kGreenLight : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: kNavy, size: 24),
                Text(label,
                    style: TextStyle(
                        color: kNavy,
                        fontSize: 11,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500)),
              ],
            ),
          ),
          if (badge > 0)
            Positioned(
              right: 4,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(10)),
                child: Text('$badge',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

// ======================================================
// HOME
// ======================================================
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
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
                decoration:
                    const BoxDecoration(color: kGreen, shape: BoxShape.circle),
                child: const Icon(Icons.check, size: 20, color: kNavy),
              ),
            ),
          ],
        ),
        RichText(
          text: const TextSpan(
            style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
            children: [
              TextSpan(text: 'City', style: TextStyle(color: kNavy)),
              TextSpan(text: 'Care', style: TextStyle(color: kGreen)),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              NavyOutlinedButton(
                icon: Icons.bolt,
                label: 'Snap & Send (3 Steps)',
                borderColor: kGreen,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SnapSendFlowScreen()),
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<List<ReportTicket>>(
                valueListenable: CityCareStore.instance.tickets,
                builder: (_, list, __) {
                  final active = list.where((t) => !t.resolved).length;
                  return NavyOutlinedButton(
                    icon: Icons.local_shipping_outlined,
                    label: active > 0
                        ? 'Live Tracking ($active active)'
                        : 'Live Tracking & Updates',
                    onTap: () => shellTab.value = 2,
                  );
                },
              ),
            ],
          ),
        ),
        const Spacer(),
      ],
    );
  }
}

class PointsCard extends StatelessWidget {
  const PointsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PointsInfo?>(
      valueListenable: pointsNotifier,
      builder: (context, info, _) {
        final points = info?.points ?? 0;
        final level = info?.level ?? 1;
        final reports = info?.reports ?? 0;
        final progress = info?.progress ?? 0.0;
        final nextLevel = info?.nextLevel;
        final toNext = info?.pointsToNext ?? 20;

        return InkWell(
          onTap: () => shellTab.value = 3,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kGreenLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kGreen, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: kNavy),
                    const SizedBox(width: 8),
                    const Text('Your contribution',
                        style: TextStyle(
                            color: kNavy, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('$points pts',
                        style: const TextStyle(
                            color: kNavy,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    color: kGreen,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  nextLevel == null && info != null
                      ? 'Level $level  •  $reports reports  •  Top level!'
                      : 'Level $level  •  $reports reports  •  $toNext pts to Level ${nextLevel ?? 2}',
                  style: const TextStyle(color: kNavy, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ======================================================
// SAFETY NOTICE (fotoğraf çekmeden önce, bir kez)
// ======================================================
Future<bool> ensureSafetyNotice(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('safety_ack') == true) return true;
  if (!context.mounted) return false;

  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(Icons.health_and_safety_outlined, color: kNavy),
          SizedBox(width: 8),
          Expanded(
            child: Text('Before you take a photo',
                style: TextStyle(
                    color: kNavy, fontSize: 17, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SafetyLine(Icons.social_distance_outlined,
              'Stay at a safe distance from the problem.'),
          _SafetyLine(Icons.emergency_outlined,
              'CityCare is not an emergency service. In an emergency call 112.'),
          _SafetyLine(Icons.no_photography_outlined,
              'Avoid faces and vehicle plates in your photo.'),
        ],
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: GreenButton(
              label: 'Got it', onTap: () => Navigator.pop(ctx, true)),
        ),
      ],
    ),
  );

  if (accepted == true) {
    await prefs.setBool('safety_ack', true);
    return true;
  }
  return false;
}

class _SafetyLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SafetyLine(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: kNavy),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(color: kNavy, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// SNAP - MARK - SEND
// ======================================================
class SnapSendFlowScreen extends StatefulWidget {
  const SnapSendFlowScreen({super.key});

  @override
  State<SnapSendFlowScreen> createState() => _SnapSendFlowScreenState();
}

class _SnapSendFlowScreenState extends State<SnapSendFlowScreen> {
  final _picker = ImagePicker();
  final _mapController = MapController();
  final _quickNoteController = TextEditingController();

  XFile? _photo;
  int? _selectedCategoryIndex;
  LatLng _location = kDefaultCenter;
  bool _locationConfirmed = false;
  bool _locating = false;
  bool _sending = false;
  bool _showOptionalNote = false;

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  @override
  void dispose() {
    _quickNoteController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  bool _insidePilotArea(LatLng p) =>
      Distance().distance(p, kDefaultCenter) <= kPilotRadiusKm * 1000;

  Future<void> _detectLocation() async {
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) _snack('Location is off. Tap the map to mark the spot.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          _snack('Location permission denied. Tap the map to mark the spot.');
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      final pt = LatLng(pos.latitude, pos.longitude);
      if (!_insidePilotArea(pt)) {
        _snack(
            'You are outside the Kocasinan pilot area. Tap the map to choose a spot.');
        return;
      }
      setState(() {
        _location = pt;
        _locationConfirmed = true;
      });
      _mapController.move(pt, 16.5);
    } catch (_) {
      // Harita varsayılan merkezde kalır, kullanıcı dokunarak seçebilir.
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _capturePhoto(ImageSource source) async {
    if (!await ensureSafetyNotice(context)) return;
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked != null && mounted) setState(() => _photo = picked);
    } catch (_) {
      if (mounted) _snack('Could not open camera or gallery.');
    }
  }

  Future<void> _oneTapSend() async {
    if (_selectedCategoryIndex == null) {
      _snack('Step 2: Please select a category.');
      return;
    }
    if (!_locationConfirmed) {
      _snack('Step 3: Tap the map to confirm the location.');
      return;
    }
    if (!_insidePilotArea(_location)) {
      _snack('CityCare currently works in Kocasinan only. Move the pin there.');
      return;
    }

    final problem = problemTypes[_selectedCategoryIndex!];
    setState(() => _sending = true);

    try {
      final res = await ApiService.submitReport(
        problem: problem.oneLine,
        lat: _location.latitude,
        lng: _location.longitude,
        description: _quickNoteController.text.trim(),
        hasPhoto: _photo != null,
      );
      if (!mounted) return;

      if (!res.ok) {
        _snack(res.message);
        return;
      }

      final store = CityCareStore.instance;
      if (res.status == 'new' && _photo != null) {
        store.localPhotos[res.reportId] = _photo!.path;
      }
      store.addNotification(
        ticketId: res.reportId,
        title: res.status == 'new'
            ? 'Forwarded to Unit • ${res.reportId}'
            : 'Confirmation added • ${res.reportId}',
        body: '${problem.oneLine} → ${res.message}',
      );
      await store.refresh();
      if (!mounted) return;

      final nav = Navigator.of(context);
      if (res.status == 'duplicate') {
        nav.pushReplacement(MaterialPageRoute(
            builder: (_) => DuplicateResultScreen(result: res)));
      } else {
        final rootContext = nav.context;
        nav.popUntil((r) => r.isFirst);
        shellTab.value = 2;
        showLivePushBanner(
          rootContext,
          title: 'Request Received • ${res.reportId}',
          body: res.message,
          onTrack: () => shellTab.value = 2,
        );
      }
    } catch (_) {
      if (mounted) {
        _snack('Could not reach the server. Check that n8n is running.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _selectedCategoryIndex != null && !_sending;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: kNavy),
        title: const TitleChip('Snap • Mark • Send'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StepHeader(
                step: '1',
                title: 'Snap (Take or Pick Photo)',
                done: _photo != null),
            const SizedBox(height: 8),
            _PhotoSnapBox(
              photoPath: _photo?.path,
              onCamera: () => _capturePhoto(ImageSource.camera),
              onGallery: () => _capturePhoto(ImageSource.gallery),
              onClear: () => setState(() => _photo = null),
            ),
            const SizedBox(height: 18),
            _StepHeader(
                step: '2',
                title: 'Mark (Issue Category)',
                done: _selectedCategoryIndex != null),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: problemTypes.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (_, idx) {
                final item = problemTypes[idx];
                final selected = _selectedCategoryIndex == idx;
                return InkWell(
                  onTap: () => setState(() => _selectedCategoryIndex = idx),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: selected ? kGreen : Colors.white,
                      border: Border.all(
                          color: kNavy, width: selected ? 2 : 1.3),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 28, color: kNavy),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(item.oneLine,
                              style: const TextStyle(
                                  color: kNavy,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                        if (selected)
                          const Icon(Icons.check_circle,
                              size: 18, color: kNavy),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            _StepHeader(
                step: '3',
                title: 'Pin Location & One-Tap Send',
                done: _locationConfirmed),
            const SizedBox(height: 8),
            Container(
              height: 165,
              decoration: BoxDecoration(
                border: Border.all(color: kNavy, width: 1.4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _location,
                        initialZoom: 15,
                        onTap: (_, pt) => setState(() {
                          _location = pt;
                          _locationConfirmed = true;
                        }),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.citycare.city_care',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _location,
                              width: 40,
                              height: 40,
                              alignment: Alignment.topCenter,
                              child: Icon(Icons.location_on,
                                  size: 40,
                                  color: _locationConfirmed
                                      ? Colors.redAccent
                                      : Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: FloatingActionButton.small(
                        heroTag: 'zeroFormGps',
                        backgroundColor: Colors.white,
                        onPressed: _locating ? null : _detectLocation,
                        child: _locating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.my_location,
                                color: kNavy, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _locationConfirmed
                      ? '${_location.latitude.toStringAsFixed(4)}, ${_location.longitude.toStringAsFixed(4)}'
                      : 'Tap the map to confirm location',
                  style: const TextStyle(color: kMuted, fontSize: 11.5),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _showOptionalNote = !_showOptionalNote),
                  icon: Icon(
                    _showOptionalNote
                        ? Icons.remove
                        : Icons.add_comment_outlined,
                    size: 15,
                    color: kNavy,
                  ),
                  label: Text(
                    _showOptionalNote ? 'Hide note' : 'Quick note (optional)',
                    style: const TextStyle(fontSize: 12, color: kNavy),
                  ),
                ),
              ],
            ),
            if (_showOptionalNote) ...[
              TextField(
                controller: _quickNoteController,
                maxLines: 2,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: 'Optional one-line note...',
                  isDense: true,
                  contentPadding: const EdgeInsets.all(10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            GreenButton(
              label: _sending ? 'Sending...' : 'One-Tap Send  ✓',
              onTap: canSend ? _oneTapSend : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final String step;
  final String title;
  final bool done;
  const _StepHeader(
      {required this.step, required this.title, required this.done});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: done ? kGreen : kNavy,
          child: Text(step,
              style: TextStyle(
                  color: done ? kNavy : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                color: kNavy, fontSize: 15, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _PhotoSnapBox extends StatelessWidget {
  final String? photoPath;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onClear;

  const _PhotoSnapBox({
    required this.photoPath,
    required this.onCamera,
    required this.onGallery,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    if (photoPath != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(File(photoPath!),
                height: 145, width: double.infinity, fit: BoxFit.cover),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: InkWell(
              onTap: onClear,
              child: const CircleAvatar(
                radius: 15,
                backgroundColor: Colors.white,
                child: Icon(Icons.close, size: 18, color: kNavy),
              ),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: _SnapActionCard(
              icon: Icons.camera_alt,
              label: 'Take Photo',
              highlighted: true,
              onTap: onCamera),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapActionCard(
              icon: Icons.photo_library_outlined,
              label: 'Choose from Gallery',
              highlighted: false,
              onTap: onGallery),
        ),
      ],
    );
  }
}

class _SnapActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback onTap;

  const _SnapActionCard({
    required this.icon,
    required this.label,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 82,
        decoration: BoxDecoration(
          color: highlighted ? kGreenLight : Colors.white,
          border: Border.all(color: kNavy, width: 1.4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: kNavy),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    color: kNavy, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// DUPLICATE RESULT ("Already being handled")
// ======================================================
class DuplicateResultScreen extends StatelessWidget {
  final SubmitResult result;
  const DuplicateResultScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final r = result.report;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: TitleChip('Already reported'),
              ),
              const Spacer(),
              const Icon(Icons.groups_outlined, size: 72, color: kNavy),
              const SizedBox(height: 12),
              const Text('Already being handled',
                  style: TextStyle(
                      color: kNavy, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(result.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kNavy, fontSize: 14)),
              const SizedBox(height: 18),
              if (r != null)
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ReportDetailScreen(ticket: r)),
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border: Border.all(color: kNavy, width: 1.4),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(r.problem.icon, color: kNavy),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text('${r.id} • ${r.problem.oneLine}',
                                  style: const TextStyle(
                                      color: kNavy,
                                      fontWeight: FontWeight.w700)),
                            ),
                            const Icon(Icons.chevron_right, color: kNavy),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            StageDot(stage: r.stage, reached: true, size: 22),
                            const SizedBox(width: 8),
                            Text(r.stage.label,
                                style: const TextStyle(
                                    color: kNavy, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${r.confirmations + 1} confirmations',
                            style:
                                const TextStyle(color: kMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              if (result.pointsEarned > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: kGreenLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('+${result.pointsEarned} pts for confirming',
                      style: const TextStyle(
                          color: kNavy, fontWeight: FontWeight.w700)),
                ),
              ],
              const Spacer(),
              GreenButton(
                label: 'Track my reports',
                onTap: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                  shellTab.value = 2;
                },
              ),
              const SizedBox(height: 10),
              NavyOutlinedButton(
                label: 'Back to home',
                onTap: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                  shellTab.value = 0;
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================
// TRACK: Parcel Tracker | Notifications
// ======================================================
class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() {
      if (_tabs.index == 1) CityCareStore.instance.markAllRead();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const PageHeader(title: 'Live Tracking & Alerts'),
        ValueListenableBuilder<bool>(
          valueListenable: CityCareStore.instance.online,
          builder: (_, online, __) => online
              ? const SizedBox.shrink()
              : Container(
                  width: double.infinity,
                  color: const Color(0xFFFFF3D6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: const Text(
                    'Offline: showing the last known updates.',
                    style: TextStyle(color: kNavy, fontSize: 12),
                  ),
                ),
        ),
        TabBar(
          controller: _tabs,
          labelColor: kNavy,
          unselectedLabelColor: kMuted,
          indicatorColor: kGreen,
          indicatorWeight: 3,
          tabs: [
            const Tab(text: 'Parcel Tracker'),
            ValueListenableBuilder<List<PushNotificationItem>>(
              valueListenable: CityCareStore.instance.notifications,
              builder: (_, list, __) {
                final c = list.where((n) => n.unread).length;
                return Tab(text: c > 0 ? 'Notifications ($c)' : 'Notifications');
              },
            ),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: const [_TrackerTab(), _NotificationsTab()],
          ),
        ),
      ],
    );
  }
}

class _TrackerTab extends StatelessWidget {
  const _TrackerTab();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ReportTicket>>(
      valueListenable: CityCareStore.instance.tickets,
      builder: (_, tickets, __) {
        return RefreshIndicator(
          color: kGreen,
          onRefresh: CityCareStore.instance.refresh,
          child: tickets.isEmpty
              ? ListView(
                  children: [
                    EmptyState(
                      icon: Icons.inbox_outlined,
                      chip: 'No reports yet',
                      body:
                          "You haven't created any reports. Tap below to report an issue in Kocasinan.",
                      buttonLabel: 'Create a report',
                      onButton: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SnapSendFlowScreen()),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: tickets.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => _TrackingCard(ticket: tickets[i]),
                ),
        );
      },
    );
  }
}

class _TrackingCard extends StatelessWidget {
  final ReportTicket ticket;
  const _TrackingCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ReportDetailScreen(ticket: t)),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
              color: kNavy, width: t.awaitingConfirmation ? 2 : 1.4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${t.id} • ${t.problem.oneLine}',
                      style: const TextStyle(
                          color: kNavy,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5)),
                ),
                if (t.isDemo) const DemoChip(),
                const Icon(Icons.chevron_right, color: kNavy),
              ],
            ),
            const SizedBox(height: 2),
            Text(t.deptLabel,
                style: const TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 8),
            StageTimeline(ticket: t),
            if (t.resolved) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.verified_outlined, size: 18, color: kNavy),
                  SizedBox(width: 6),
                  Text('Resolved • confirmed by you',
                      style: TextStyle(color: kNavy, fontSize: 12.5)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotificationsTab extends StatelessWidget {
  const _NotificationsTab();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<PushNotificationItem>>(
      valueListenable: CityCareStore.instance.notifications,
      builder: (_, items, __) {
        if (items.isEmpty) {
          return ListView(
            children: const [
              EmptyState(
                icon: Icons.notifications_none,
                chip: 'No notifications',
                body:
                    "You don't have any notifications yet. We'll let you know about updates here.",
              ),
            ],
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final n = items[i];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: n.unread
                    ? kGreenLight.withValues(alpha: 0.45)
                    : Colors.white,
                border: Border.all(color: kNavy, width: 1.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notifications_active_outlined,
                      color: kNavy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(n.title,
                                  style: const TextStyle(
                                      color: kNavy,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5)),
                            ),
                            Text(formatStamp(n.time),
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(n.body,
                            style: const TextStyle(
                                color: kNavy, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ======================================================
// REPORT DETAIL + citizen confirmation
// ======================================================
class ReportDetailScreen extends StatefulWidget {
  final ReportTicket ticket;
  const ReportDetailScreen({super.key, required this.ticket});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  bool _busy = false;

  Future<void> _respond(ReportTicket t, bool fixed) async {
    setState(() => _busy = true);
    String msg;
    try {
      final res = await CityCareStore.instance.confirmFix(t, fixed);
      msg = res.message;
    } catch (_) {
      msg = 'Could not reach the server. Try again.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ReportTicket>>(
      valueListenable: CityCareStore.instance.tickets,
      builder: (_, list, __) {
        final live = list.where((x) => x.id == widget.ticket.id);
        final t = live.isNotEmpty ? live.first : widget.ticket;
        final photoPath = CityCareStore.instance.localPhotos[t.id];

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: kNavy),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${t.id} • ${t.problem.oneLine}',
                                style: const TextStyle(
                                    color: kNavy,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                            Text(t.deptLabel,
                                style: const TextStyle(
                                    color: kMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                      if (t.isDemo) const DemoChip(),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 130,
                          child: Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: photoPath != null
                                      ? Image.file(File(photoPath),
                                          fit: BoxFit.cover,
                                          height: double.infinity)
                                      : Container(
                                          color: kGreenLight,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.photo_outlined,
                                                  color: kNavy, size: 32),
                                              const SizedBox(height: 4),
                                              Text(
                                                t.hasPhoto
                                                    ? 'Photo attached'
                                                    : 'No photo',
                                                style: const TextStyle(
                                                    color: kNavy,
                                                    fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Stack(
                                    children: [
                                      FlutterMap(
                                        options: MapOptions(
                                          initialCenter: t.location,
                                          initialZoom: 16,
                                          interactionOptions:
                                              const InteractionOptions(
                                                  flags:
                                                      InteractiveFlag.none),
                                        ),
                                        children: [
                                          TileLayer(
                                            urlTemplate:
                                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                            userAgentPackageName:
                                                'com.citycare.city_care',
                                          ),
                                          MarkerLayer(markers: [
                                            Marker(
                                              point: t.location,
                                              width: 36,
                                              height: 36,
                                              alignment: Alignment.topCenter,
                                              child: const Icon(
                                                  Icons.location_on,
                                                  size: 36,
                                                  color: Colors.redAccent),
                                            ),
                                          ]),
                                        ],
                                      ),
                                      Positioned(
                                        left: 6,
                                        bottom: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            border: Border.all(color: kNavy),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Text('Kocasinan',
                                              style: TextStyle(
                                                  color: kNavy, fontSize: 11)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            border: Border.all(color: kNavy, width: 1.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            t.description.isEmpty
                                ? 'No description added.'
                                : t.description,
                            style: const TextStyle(color: kNavy, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            border: Border.all(color: kNavy, width: 1.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: StageTimeline(ticket: t, detailed: true),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${t.confirmations + 1} people reported or confirmed this issue.',
                          style: const TextStyle(color: kMuted, fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        if (t.awaitingConfirmation) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: kAmber,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.warning_amber_rounded,
                                    color: kNavy),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Awaiting citizen confirmation',
                                          style: TextStyle(
                                              color: kNavy,
                                              fontWeight: FontWeight.w700)),
                                      Text(
                                          'Report stays open until you confirm.',
                                          style: TextStyle(
                                              color: kNavy, fontSize: 12.5)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (t.isMine || t.isDemo) ...[
                            GreenButton(
                              label: _busy ? 'Please wait...' : 'Is it fixed? Confirm',
                              onTap: _busy ? null : () => _respond(t, true),
                            ),
                            const SizedBox(height: 10),
                            NavyOutlinedButton(
                              label: 'Not fixed yet',
                              onTap: _busy ? null : () => _respond(t, false),
                            ),
                            const SizedBox(height: 8),
                            const Center(
                              child: Text('Not fixed yet → keep report open',
                                  style:
                                      TextStyle(color: kMuted, fontSize: 12)),
                            ),
                          ],
                        ],
                        if (t.resolved)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: kGreenLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.verified_outlined, color: kNavy),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Resolved. Thanks for confirming!',
                                    style: TextStyle(
                                        color: kNavy,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
