import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'api_service.dart';

// ---------- Colors ----------
const kGreen = Color(0xFF8DB36F);
const kGreenLight = Color(0xFFDCEBD1);
const kNavy = Color(0xFF2F4858);
const kMuted = Color(0xFF6B7C85);

// Default initial map center (Kocasinan, Kayseri)
const kDefaultCenter = LatLng(38.7225, 35.4870);

// ---------- Data Models ----------
class ProblemType {
  final String title;
  final IconData icon;
  final String department;

  const ProblemType(this.title, this.icon, this.department);
}

const problemTypes = [
  ProblemType(
    'Street Light\nMalfunction',
    Icons.lightbulb_outline,
    'KCETAŞ / Street Lighting Unit',
  ),
  ProblemType(
    'Water Leak\n(burst pipe)',
    Icons.water_drop_outlined,
    'KASKİ / Water & Sewerage',
  ),
  ProblemType(
    'Road\nDamage',
    Icons.add_road,
    'Kocasinan Public Works',
  ),
  ProblemType(
    'Sidewalk\nIssue',
    Icons.directions_walk,
    'Kocasinan Municipal Works',
  ),
];

enum TrackingStage {
  received('Request Received', 'Your report has been logged and verified.'),
  forwarded('Forwarded to Unit', 'Routed to the responsible department.'),
  teamAssigned('Field Team Assigned', 'A local field crew has been dispatched.'),
  completed('Repair Completed', 'Field repair finished and ticket closed.');

  final String label;
  final String detail;
  const TrackingStage(this.label, this.detail);

  TrackingStage? get next {
    final nextIndex = index + 1;
    if (nextIndex < TrackingStage.values.length) {
      return TrackingStage.values[nextIndex];
    }
    return null;
  }
}

class ReportTicket {
  final String id;
  final ProblemType problem;
  final LatLng location;
  final String? photoPath;
  final String note;
  final DateTime createdAt;
  final int pointsEarned;
  final String statusTag;
  TrackingStage stage;
  final List<String> stageTimestamps;

  ReportTicket({
    required this.id,
    required this.problem,
    required this.location,
    this.photoPath,
    this.note = '',
    required this.createdAt,
    this.pointsEarned = 0,
    this.statusTag = 'new',
    this.stage = TrackingStage.received,
    List<String>? stageTimestamps,
  }) : stageTimestamps = stageTimestamps ?? [_formatClock(createdAt)];

  static String _formatClock(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void advanceStage() {
    final nextStage = stage.next;
    if (nextStage != null) {
      stage = nextStage;
      stageTimestamps.add(_formatClock(DateTime.now()));
    }
  }
}

class PushNotificationItem {
  final String id;
  final String ticketId;
  final String title;
  final String body;
  final DateTime time;
  bool unread;

  PushNotificationItem({
    required this.id,
    required this.ticketId,
    required this.title,
    required this.body,
    required this.time,
    this.unread = true,
  });
}

// ---------- Central Tracking & Notification Store ----------
class CityCareStore {
  CityCareStore._();
  static final CityCareStore instance = CityCareStore._();

  final ValueNotifier<List<ReportTicket>> tickets =
      ValueNotifier<List<ReportTicket>>([
    ReportTicket(
      id: 'CC-1042',
      problem: problemTypes[0],
      location: const LatLng(38.7225, 35.4870),
      note: 'Street light is out',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      pointsEarned: 15,
      statusTag: 'new',
      stage: TrackingStage.teamAssigned,
      stageTimestamps: ['14:10', '14:25', '15:05'],
    ),
    ReportTicket(
      id: 'CC-1038',
      problem: problemTypes[1],
      location: const LatLng(38.7240, 35.4890),
      note: 'Water leaking near curb',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      pointsEarned: 10,
      statusTag: 'new',
      stage: TrackingStage.completed,
      stageTimestamps: ['09:00', '09:30', '11:15', '16:40'],
    ),
  ]);

  final ValueNotifier<List<PushNotificationItem>> notifications =
      ValueNotifier<List<PushNotificationItem>>([
    PushNotificationItem(
      id: 'N-1',
      ticketId: 'CC-1042',
      title: 'Field Team Assigned • CC-1042',
      body: 'A field crew has been dispatched for Street Light Malfunction.',
      time: DateTime.now().subtract(const Duration(minutes: 45)),
    ),
  ]);

  void addTicket(ReportTicket ticket) {
    tickets.value = [ticket, ...tickets.value];
    pushNotification(
      ticketId: ticket.id,
      title: '${ticket.stage.label} • ${ticket.id}',
      body:
          '${ticket.problem.title.replaceAll('\n', ' ')} → ${ticket.stage.detail}',
    );
  }

  void advanceTicketStage(String ticketId) {
    final updated = tickets.value.map((t) {
      if (t.id == ticketId && t.stage.next != null) {
        t.advanceStage();
        pushNotification(
          ticketId: t.id,
          title: '${t.stage.label} • ${t.id}',
          body:
              '${t.problem.title.replaceAll('\n', ' ')} → ${t.stage.detail}',
        );
      }
      return t;
    }).toList();
    tickets.value = updated;
  }

  void pushNotification({
    required String ticketId,
    required String title,
    required String body,
  }) {
    final item = PushNotificationItem(
      id: 'N-${DateTime.now().microsecondsSinceEpoch}',
      ticketId: ticketId,
      title: title,
      body: body,
      time: DateTime.now(),
    );
    notifications.value = [item, ...notifications.value];
  }

  void markAllRead() {
    notifications.value = notifications.value
        .map(
          (n) => PushNotificationItem(
            id: n.id,
            ticketId: n.ticketId,
            title: n.title,
            body: n.body,
            time: n.time,
            unread: false,
          ),
        )
        .toList();
  }
}

void showLivePushBanner(
  BuildContext context, {
  required String title,
  required String body,
  VoidCallback? onOpenTracking,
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
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        action: onOpenTracking == null
            ? null
            : SnackBarAction(
                label: 'Track',
                textColor: kGreen,
                onPressed: onOpenTracking,
              ),
      ),
    );
}

// ======================================================
// 1) HOME SCREEN
// ======================================================
class CityCareHomeScreen extends StatelessWidget {
  const CityCareHomeScreen({super.key});

  void _openTracking(BuildContext context, {int initialTab = 0}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TrackingAndNotificationsScreen(initialTab: initialTab),
      ),
    );
  }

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
                  _OutlinedButton(
                    icon: Icons.bolt,
                    label: 'Snap & Send (3 Steps)',
                    borderColor: kGreen,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SnapSendFlowScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<List<ReportTicket>>(
                    valueListenable: CityCareStore.instance.tickets,
                    builder: (_, list, __) {
                      final activeCount = list
                          .where((t) => t.stage != TrackingStage.completed)
                          .length;
                      return _OutlinedButton(
                        icon: Icons.local_shipping_outlined,
                        label: activeCount > 0
                            ? 'Live Tracking ($activeCount active)'
                            : 'Live Tracking & Updates',
                        borderColor: kNavy,
                        onTap: () => _openTracking(context, initialTab: 0),
                      );
                    },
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
                children: [
                  const _NavIcon(Icons.home_outlined, active: true),
                  ValueListenableBuilder<List<PushNotificationItem>>(
                    valueListenable: CityCareStore.instance.notifications,
                    builder: (_, items, __) {
                      final unread = items.where((n) => n.unread).length;
                      return _NavIcon(
                        Icons.notifications_none,
                        badgeCount: unread,
                        onTap: () => _openTracking(context, initialTab: 1),
                      );
                    },
                  ),
                  _NavIcon(
                    Icons.local_shipping_outlined,
                    onTap: () => _openTracking(context, initialTab: 0),
                  ),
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
        label: Text(
          label,
          style: const TextStyle(
            color: kNavy,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borderColor, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final int badgeCount;
  final VoidCallback? onTap;

  const _NavIcon(
    this.icon, {
    this.active = false,
    this.badgeCount = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 56,
            height: 44,
            decoration: BoxDecoration(
              color: active ? kGreenLight : Colors.white,
              border: Border.all(color: kNavy, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: kNavy),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ======================================================
// 2) 3-STEP "SNAP - MARK - SEND" FLOW (ZERO-FORM)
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
    _detectLocationSilently();
  }

  @override
  void dispose() {
    _quickNoteController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _detectLocationSilently() async {
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final pt = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _location = pt;
        _locationConfirmed = true;
      });
      _mapController.move(pt, 16.5);
    } catch (_) {
      // Default Kocasinan center remains selectable on the map.
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _capturePhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() {
          _photo = picked;
          _locationConfirmed = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open camera or gallery.')),
      );
    }
  }

  Future<void> _oneTapSend() async {
    if (_selectedCategoryIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Step 2: Please select a category.')),
      );
      return;
    }

    final problem = problemTypes[_selectedCategoryIndex!];
    setState(() => _sending = true);

    int earnedPts = 0;
    String statusTag = 'new';
    String bannerTitle = 'Request Received';
    String bannerBody =
        '${problem.title.replaceAll('\n', ' ')} submitted. Track progress live anytime.';

    try {
      final SubmitResult res = await ApiService.submitReport(
        problem: problem.title.replaceAll('\n', ' '),
        lat: _location.latitude,
        lng: _location.longitude,
        description: _quickNoteController.text.trim(),
        hasPhoto: _photo != null,
      );
      earnedPts = res.pointsEarned;
      statusTag = res.status;
      bannerTitle = '${res.message} (+$earnedPts pts)';
    } catch (_) {
      bannerTitle = 'Saved to Local Tracking';
      bannerBody = 'Server unreachable, but your live tracking ticket is active.';
    }

    if (!mounted) return;

    final ticketId =
        'CC-${1050 + CityCareStore.instance.tickets.value.length}';
    final ticket = ReportTicket(
      id: ticketId,
      problem: problem,
      location: _location,
      photoPath: _photo?.path,
      note: _quickNoteController.text.trim(),
      createdAt: DateTime.now(),
      pointsEarned: earnedPts,
      statusTag: statusTag,
      stage: TrackingStage.received,
    );

    CityCareStore.instance.addTicket(ticket);
    setState(() => _sending = false);

    final nav = Navigator.of(context);
    final rootContext = nav.context;

    nav.popUntil((route) => route.isFirst);

    showLivePushBanner(
      rootContext,
      title: '$bannerTitle • $ticketId',
      body: bannerBody,
      onOpenTracking: () {
        Navigator.push(
          rootContext,
          MaterialPageRoute(
            builder: (_) => const TrackingAndNotificationsScreen(initialTab: 0),
          ),
        );
      },
    );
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
        title: const _TitleChip('Snap • Mark • Send'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- STEP 1: SNAP ----------
            _StepHeader(
              step: '1',
              title: 'Snap (Take or Pick Photo)',
              done: _photo != null,
            ),
            const SizedBox(height: 8),
            _PhotoSnapBox(
              photoPath: _photo?.path,
              onCamera: () => _capturePhoto(ImageSource.camera),
              onGallery: () => _capturePhoto(ImageSource.gallery),
              onClear: () => setState(() => _photo = null),
            ),
            const SizedBox(height: 18),

            // ---------- STEP 2: MARK (ICON CATEGORY) ----------
            _StepHeader(
              step: '2',
              title: 'Mark (Issue Category)',
              done: _selectedCategoryIndex != null,
            ),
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
                        color: kNavy,
                        width: selected ? 2 : 1.3,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 28, color: kNavy),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.title.replaceAll('\n', ' '),
                            style: const TextStyle(
                              color: kNavy,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (selected)
                          const Icon(
                            Icons.check_circle,
                            size: 18,
                            color: kNavy,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 18),

            // ---------- STEP 3: PIN LOCATION & ONE-TAP SEND ----------
            _StepHeader(
              step: '3',
              title: 'Pin Location & One-Tap Send',
              done: _locationConfirmed,
            ),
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
                              child: const Icon(
                                Icons.location_on,
                                size: 40,
                                color: Colors.redAccent,
                              ),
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
                        onPressed: _locating ? null : _detectLocationSilently,
                        child: _locating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.my_location,
                                color: kNavy,
                                size: 18,
                              ),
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
                  '${_location.latitude.toStringAsFixed(4)}, ${_location.longitude.toStringAsFixed(4)}',
                  style: const TextStyle(color: kMuted, fontSize: 11.5),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _showOptionalNote = !_showOptionalNote),
                  icon: Icon(
                    _showOptionalNote ? Icons.remove : Icons.add_comment_outlined,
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
                decoration: InputDecoration(
                  hintText: 'Optional one-line note...',
                  isDense: true,
                  contentPadding: const EdgeInsets.all(10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            _GreenButton(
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

  const _StepHeader({
    required this.step,
    required this.title,
    required this.done,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: done ? kGreen : kNavy,
          child: Text(
            step,
            style: TextStyle(
              color: done ? kNavy : Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: kNavy,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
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
            child: Image.file(
              File(photoPath!),
              height: 145,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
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
            onTap: onCamera,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapActionCard(
            icon: Icons.photo_library_outlined,
            label: 'Choose from Gallery',
            highlighted: false,
            onTap: onGallery,
          ),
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
            Text(
              label,
              style: const TextStyle(
                color: kNavy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// 3) PARCEL TRACKING MODEL: LIVE STATUS BAR & NOTIFICATIONS
// ======================================================
class TrackingAndNotificationsScreen extends StatefulWidget {
  final int initialTab;
  const TrackingAndNotificationsScreen({super.key, this.initialTab = 0});

  @override
  State<TrackingAndNotificationsScreen> createState() =>
      _TrackingAndNotificationsScreenState();
}

class _TrackingAndNotificationsScreenState
    extends State<TrackingAndNotificationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  Timer? _autoProgressTimer;
  bool _autoSimulating = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    if (widget.initialTab == 1) {
      CityCareStore.instance.markAllRead();
    }
    _tabController.addListener(() {
      if (_tabController.index == 1) {
        CityCareStore.instance.markAllRead();
      }
    });
  }

  @override
  void dispose() {
    _autoProgressTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _toggleAutoSimulation() {
    if (_autoSimulating) {
      _autoProgressTimer?.cancel();
      setState(() => _autoSimulating = false);
      return;
    }

    setState(() => _autoSimulating = true);
    _autoProgressTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      final active = CityCareStore.instance.tickets.value
          .where((t) => t.stage.next != null)
          .toList();

      if (active.isEmpty) {
        timer.cancel();
        if (mounted) setState(() => _autoSimulating = false);
        return;
      }

      final target = active.first;
      CityCareStore.instance.advanceTicketStage(target.id);
      if (mounted) {
        showLivePushBanner(
          context,
          title: '${target.stage.label} • ${target.id}',
          body: target.stage.detail,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: kNavy),
        title: const _TitleChip('Live Tracking & Alerts'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _autoSimulating
                ? 'Stop live stage simulation'
                : 'Start live stage simulation',
            onPressed: _toggleAutoSimulation,
            icon: Icon(
              _autoSimulating ? Icons.pause_circle : Icons.play_circle_outline,
              color: _autoSimulating ? kGreen : kNavy,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: kNavy,
          unselectedLabelColor: kMuted,
          indicatorColor: kGreen,
          indicatorWeight: 3,
          tabs: [
            const Tab(text: 'Parcel Tracker (4 Stages)'),
            ValueListenableBuilder<List<PushNotificationItem>>(
              valueListenable: CityCareStore.instance.notifications,
              builder: (_, list, __) {
                final count = list.where((n) => n.unread).length;
                return Tab(
                  text: count > 0 ? 'Notifications ($count)' : 'Notifications',
                );
              },
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _LiveTrackingTab(
            onAdvanceOne: (ticket) {
              CityCareStore.instance.advanceTicketStage(ticket.id);
              showLivePushBanner(
                context,
                title: '${ticket.stage.label} • ${ticket.id}',
                body: ticket.stage.detail,
              );
            },
          ),
          const _NotificationsTab(),
        ],
      ),
    );
  }
}

class _LiveTrackingTab extends StatelessWidget {
  final ValueChanged<ReportTicket> onAdvanceOne;

  const _LiveTrackingTab({required this.onAdvanceOne});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ReportTicket>>(
      valueListenable: CityCareStore.instance.tickets,
      builder: (_, tickets, __) {
        if (tickets.isEmpty) {
          return const Center(
            child: Text(
              'No active reports yet.',
              style: TextStyle(color: kMuted),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: tickets.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (_, idx) {
            final t = tickets[idx];
            return _CargoTrackingCard(
              ticket: t,
              onAdvance: t.stage.next == null ? null : () => onAdvanceOne(t),
            );
          },
        );
      },
    );
  }
}

class _CargoTrackingCard extends StatelessWidget {
  final ReportTicket ticket;
  final VoidCallback? onAdvance;

  const _CargoTrackingCard({
    required this.ticket,
    required this.onAdvance,
  });

  @override
  Widget build(BuildContext context) {
    final currentIndex = ticket.stage.index;
    final stages = TrackingStage.values;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: kNavy, width: 1.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: kGreenLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ticket.id,
                  style: const TextStyle(
                    color: kNavy,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ticket.problem.title.replaceAll('\n', ' '),
                  style: const TextStyle(
                    color: kNavy,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Icon(ticket.problem.icon, color: kNavy, size: 22),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            ticket.pointsEarned > 0
                ? '${ticket.problem.department}  •  +${ticket.pointsEarned} pts (${ticket.statusTag})'
                : ticket.problem.department,
            style: const TextStyle(color: kMuted, fontSize: 12),
          ),
          const SizedBox(height: 14),

          // 4-Stage Parcel Progress Bar
          Row(
            children: List.generate(stages.length * 2 - 1, (i) {
              if (i.isOdd) {
                final connectorIndex = i ~/ 2;
                final reached = connectorIndex < currentIndex;
                return Expanded(
                  child: Container(
                    height: 3,
                    color: reached ? kGreen : Colors.grey.shade300,
                  ),
                );
              }

              final stepIndex = i ~/ 2;
              final completed = stepIndex <= currentIndex;
              final isCurrent = stepIndex == currentIndex;

              return Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: completed ? kGreen : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: completed ? kNavy : Colors.grey.shade400,
                    width: isCurrent ? 2.2 : 1.4,
                  ),
                ),
                child: Center(
                  child: completed
                      ? const Icon(Icons.check, size: 14, color: kNavy)
                      : Text(
                          '${stepIndex + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: stages.map((st) {
              final active = st.index <= currentIndex;
              return Expanded(
                child: Text(
                  st.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: active ? kNavy : kMuted,
                    fontWeight: st.index == currentIndex
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 18, color: kNavy),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${ticket.stage.label}: ${ticket.stage.detail}',
                    style: const TextStyle(color: kNavy, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),

          if (onAdvance != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onAdvance,
                icon: const Icon(Icons.fast_forward, size: 16, color: kNavy),
                label: Text(
                  'Next Stage: ${ticket.stage.next!.label}',
                  style: const TextStyle(color: kNavy, fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: kNavy),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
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
          return const Center(
            child: Text(
              'No notifications yet.',
              style: TextStyle(color: kMuted),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, idx) {
            final item = items[idx];
            final hh = item.time.hour.toString().padLeft(2, '0');
            final mm = item.time.minute.toString().padLeft(2, '0');

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: item.unread
                    ? kGreenLight.withValues(alpha: 0.45)
                    : Colors.white,
                border: Border.all(color: kNavy, width: 1.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notifications_active_outlined, color: kNavy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: const TextStyle(
                                  color: kNavy,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              '$hh:$mm',
                              style: const TextStyle(
                                color: kMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.body,
                          style: const TextStyle(color: kNavy, fontSize: 12.5),
                        ),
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

// ---------- Common Widgets ----------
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
          fontSize: 15,
          fontWeight: FontWeight.w600,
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
        child: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}