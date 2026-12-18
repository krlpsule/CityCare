import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Android emülatör: 10.0.2.2  |  Gerçek telefon: bilgisayarın yerel IP'si
// örn. http://192.168.1.20:5678/webhook
const String kBaseUrl = 'http://10.0.2.2:5678/webhook';

// Çizimlerdeki "Demo" etiketli örnek raporlar ve sahte katılımcılar.
// Gerçek kullanıcı testinde false yap.
const bool kShowDemoData = true;

const LatLng kDefaultCenter = LatLng(38.7225, 35.4870); // Kocasinan
const double kPilotRadiusKm = 15;

// ======================================================
// MODELS
// ======================================================
class ProblemType {
  final String key;
  final String title;
  final IconData icon;
  final String department;

  const ProblemType(this.key, this.title, this.icon, this.department);

  String get oneLine => title.replaceAll('\n', ' ');
}

const problemTypes = [
  ProblemType(
    'street_light',
    'Street Light\nMalfunction',
    Icons.lightbulb_outline,
    'KCETAŞ / Street Lighting Unit',
  ),
  ProblemType(
    'water_leak',
    'Water Leak\n(burst pipe)',
    Icons.water_drop_outlined,
    'KASKİ / Water & Sewerage',
  ),
  ProblemType(
    'road_damage',
    'Road\nDamage',
    Icons.add_road,
    'Kocasinan Public Works',
  ),
  ProblemType(
    'sidewalk',
    'Sidewalk\nIssue',
    Icons.directions_walk,
    'Kocasinan Municipal Works',
  ),
];

ProblemType problemByKey(String? key) =>
    problemTypes.firstWhere((p) => p.key == key, orElse: () => problemTypes[0]);

enum TrackingStage {
  received(
    'received',
    'Request Received',
    'Your report has been logged and verified.',
  ),
  forwarded(
    'forwarded',
    'Forwarded to Unit',
    'Routed to the responsible department.',
  ),
  teamAssigned(
    'team_assigned',
    'Field Team Assigned',
    'A local field crew has been dispatched.',
  ),
  completed(
    'completed',
    'Repair Completed',
    'Field repair finished. Waiting for your confirmation.',
  );

  final String api;
  final String label;
  final String detail;
  const TrackingStage(this.api, this.label, this.detail);

  static TrackingStage fromApi(String? s) => TrackingStage.values.firstWhere(
    (e) => e.api == s,
    orElse: () => TrackingStage.received,
  );
}

class ReportTicket {
  final String id;
  final ProblemType problem;
  final String deptLabel;
  final LatLng location;
  final String description;
  final bool hasPhoto;
  final DateTime createdAt;
  final bool isDemo;
  final bool isMine;
  TrackingStage stage;
  Map<TrackingStage, DateTime> times;
  int confirmations;
  String citizenStatus; // none | pending | confirmed

  ReportTicket({
    required this.id,
    required this.problem,
    required this.deptLabel,
    required this.location,
    required this.createdAt,
    this.description = '',
    this.hasPhoto = false,
    this.isDemo = false,
    this.isMine = true,
    this.stage = TrackingStage.received,
    Map<TrackingStage, DateTime>? times,
    this.confirmations = 0,
    this.citizenStatus = 'none',
  }) : times = times ?? {};

  bool get awaitingConfirmation =>
      stage == TrackingStage.completed && citizenStatus == 'pending';
  bool get resolved => citizenStatus == 'confirmed';

  factory ReportTicket.fromJson(Map<String, dynamic> j) {
    final times = <TrackingStage, DateTime>{};
    final raw = (j['times'] as Map?) ?? {};
    for (final s in TrackingStage.values) {
      final v = raw[s.api];
      if (v is String) {
        final d = DateTime.tryParse(v);
        if (d != null) times[s] = d.toLocal();
      }
    }
    final problem = problemByKey(j['type']?.toString());
    return ReportTicket(
      id: j['id'].toString(),
      problem: problem,
      deptLabel: (j['deptLabel'] ?? problem.department).toString(),
      location: LatLng(
        (j['lat'] as num).toDouble(),
        (j['lng'] as num).toDouble(),
      ),
      description: (j['description'] ?? '').toString(),
      hasPhoto: j['hasPhoto'] == true,
      createdAt:
          DateTime.tryParse((j['createdAt'] ?? '').toString())?.toLocal() ??
          DateTime.now(),
      isMine: j['isOwner'] == true,
      stage: TrackingStage.fromApi(j['stage']?.toString()),
      times: times,
      confirmations: (j['confirmations'] ?? 0) as int,
      citizenStatus: (j['citizenStatus'] ?? 'none').toString(),
    );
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

class SubmitResult {
  final bool ok;
  final String status; // new | duplicate | invalid
  final String message;
  final int pointsEarned;
  final String reportId;
  final ReportTicket? report;

  SubmitResult({
    required this.ok,
    required this.status,
    required this.message,
    required this.pointsEarned,
    required this.reportId,
    this.report,
  });

  factory SubmitResult.fromJson(Map<String, dynamic> j, int httpCode) {
    return SubmitResult(
      ok: httpCode == 200,
      status: (j['status'] ?? 'error').toString(),
      message: (j['message'] ?? 'Unexpected response.').toString(),
      pointsEarned: (j['pointsEarned'] ?? 0) as int,
      reportId: (j['reportId'] ?? '').toString(),
      report: j['report'] is Map
          ? ReportTicket.fromJson(Map<String, dynamic>.from(j['report']))
          : null,
    );
  }
}

class LeaderEntry {
  final String name;
  final int points;
  final bool isYou;
  const LeaderEntry(this.name, this.points, {this.isYou = false});
}

class PointsInfo {
  final int points;
  final int reports;
  final int confirmations;
  final int level;
  final int? nextLevel;
  final int? nextMin;
  final int pointsToNext;
  final double progress;
  final List<LeaderEntry> leaderboard;

  PointsInfo({
    required this.points,
    required this.reports,
    required this.confirmations,
    required this.level,
    required this.nextLevel,
    required this.nextMin,
    required this.pointsToNext,
    required this.progress,
    required this.leaderboard,
  });

  factory PointsInfo.fromJson(Map<String, dynamic> j) => PointsInfo(
    points: (j['points'] ?? 0) as int,
    reports: (j['reports'] ?? 0) as int,
    confirmations: (j['confirmations'] ?? 0) as int,
    level: (j['level'] ?? 1) as int,
    nextLevel: j['nextLevel'] as int?,
    nextMin: j['nextMin'] as int?,
    pointsToNext: (j['pointsToNext'] ?? 0) as int,
    progress: ((j['progress'] ?? 0) as num).toDouble().clamp(0.0, 1.0),
    leaderboard: ((j['leaderboard'] as List?) ?? [])
        .map(
          (e) => LeaderEntry(
            e['name'].toString(),
            (e['points'] ?? 0) as int,
            isYou: e['isYou'] == true,
          ),
        )
        .toList(),
  );
}

final ValueNotifier<PointsInfo?> pointsNotifier = ValueNotifier(null);

double susScore(List<int> a) {
  var sum = 0;
  for (var i = 0; i < a.length; i++) {
    sum += i.isEven ? a[i] - 1 : 5 - a[i];
  }
  return sum * 2.5;
}

// ======================================================
// API
// ======================================================
class ApiService {
  static Future<String> userId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('citycare_user_id');
    if (id == null) {
      id =
          'user_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';
      await prefs.setString('citycare_user_id', id);
    }
    return id;
  }

  static Map<String, dynamic> _decode(http.Response r) {
    try {
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d is Map<String, dynamic> ? d : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<SubmitResult> submitReport({
    required String problem,
    required double lat,
    required double lng,
    required String description,
    required bool hasPhoto,
  }) async {
    final uid = await userId();
    final res = await http
        .post(
          Uri.parse('$kBaseUrl/report'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': uid,
            'problem': problem,
            'lat': lat,
            'lng': lng,
            'description': description,
            'hasPhoto': hasPhoto,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return SubmitResult.fromJson(_decode(res), res.statusCode);
  }

  static Future<List<ReportTicket>> _fetchList(String path) async {
    final uid = await userId();
    final res = await http
        .get(Uri.parse('$kBaseUrl/$path?userId=$uid'))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final list = (_decode(res)['reports'] as List?) ?? [];
    return list
        .map((e) => ReportTicket.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<List<ReportTicket>> fetchMyReports() =>
      _fetchList('my-reports');
  static Future<List<ReportTicket>> fetchNearby() => _fetchList('nearby');

  static Future<({bool ok, String message})> confirmFix(
    String id,
    bool fixed,
  ) async {
    final uid = await userId();
    final res = await http
        .post(
          Uri.parse('$kBaseUrl/confirm'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'id': id, 'userId': uid, 'fixed': fixed}),
        )
        .timeout(const Duration(seconds: 10));
    final d = _decode(res);
    return (
      ok: res.statusCode == 200,
      message: (d['message'] ?? 'Something went wrong.').toString(),
    );
  }

  static Future<void> submitSus(List<int> answers) async {
    final uid = await userId();
    final res = await http
        .post(
          Uri.parse('$kBaseUrl/sus'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'userId': uid, 'answers': answers}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception('SUS failed');
  }

  static Future<void> loadPoints() async {
    try {
      final uid = await userId();
      final res = await http
          .get(Uri.parse('$kBaseUrl/points?userId=$uid'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        pointsNotifier.value = PointsInfo.fromJson(_decode(res));
      }
    } catch (_) {
      // Sunucu kapalıysa sessizce geç.
    }
  }
}

// ======================================================
// STORE: raporlar sunucudan gelir, 8 sn'de bir yenilenir
// ======================================================
class CityCareStore {
  CityCareStore._();
  static final CityCareStore instance = CityCareStore._();

  final ValueNotifier<List<ReportTicket>> tickets =
      ValueNotifier<List<ReportTicket>>(<ReportTicket>[]);
  final ValueNotifier<List<ReportTicket>> nearby =
      ValueNotifier<List<ReportTicket>>(<ReportTicket>[]);
  final ValueNotifier<List<PushNotificationItem>> notifications =
      ValueNotifier<List<PushNotificationItem>>(<PushNotificationItem>[]);
  final ValueNotifier<bool> online = ValueNotifier<bool>(true);

  // Bu cihazdan gönderilen fotoğrafların yerel yolları (sunucuya yüklenmiyor)
  final Map<String, String> localPhotos = {};

  List<ReportTicket> _real = [];
  List<ReportTicket> _nearbyReal = [];
  late final List<ReportTicket> _demo = kShowDemoData ? _seedDemo() : [];
  Timer? _timer;
  bool _firstLoad = true;
  bool _seeded = false;

  void startPolling() {
    if (!_seeded) {
      _seeded = true;
      if (kShowDemoData) {
        notifications.value = [
          PushNotificationItem(
            id: 'N-demo',
            ticketId: 'CC-1042',
            title: 'Field Team Assigned • CC-1042',
            body:
                'A field crew has been dispatched for Street Light Malfunction.',
            time: DateTime.now().subtract(const Duration(minutes: 45)),
          ),
        ];
      }
      _publish();
    }
    _timer ??= Timer.periodic(const Duration(seconds: 8), (_) => refresh());
    refresh();
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  void _publish() {
    tickets.value = [..._real, ..._demo];
    nearby.value = [..._nearbyReal, ..._demo];
  }

  Future<void> refresh() async {
    try {
      final mine = await ApiService.fetchMyReports();
      final nearbyAll = await ApiService.fetchNearby();
      final old = {for (final t in _real) t.id: t.stage};

      if (!_firstLoad) {
        for (final t in mine) {
          final before = old[t.id];
          if (before != null && before != t.stage) {
            addNotification(
              ticketId: t.id,
              title: '${t.stage.label} • ${t.id}',
              body: '${t.problem.oneLine} → ${t.stage.detail}',
            );
          }
        }
      }
      _real = mine;
      _nearbyReal = nearbyAll;
      _firstLoad = false;
      online.value = true;
      _publish();
      await ApiService.loadPoints();
    } catch (_) {
      online.value = false;
    }
  }

  void addNotification({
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
    if (notifications.value.every((n) => !n.unread)) return;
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

  /// Vatandaş onayı. Demo raporlar yerelde, gerçek raporlar n8n'de güncellenir.
  Future<({bool ok, String message})> confirmFix(
    ReportTicket t,
    bool fixed,
  ) async {
    if (t.isDemo) {
      if (fixed) {
        t.citizenStatus = 'confirmed';
      } else {
        t.stage = TrackingStage.forwarded;
        t.times.remove(TrackingStage.teamAssigned);
        t.times.remove(TrackingStage.completed);
        t.citizenStatus = 'none';
      }
      _publish();
      return (
        ok: true,
        message: fixed
            ? 'Thanks for confirming! (demo report)'
            : 'Report reopened. (demo report)',
      );
    }
    final res = await ApiService.confirmFix(t.id, fixed);
    await refresh();
    return res;
  }

  static List<ReportTicket> _seedDemo() {
    final n = DateTime.now();
    DateTime at(int h, int m) => DateTime(n.year, n.month, n.day, h, m);
    return [
      ReportTicket(
        id: 'CC-1042',
        problem: problemTypes[0],
        deptLabel: 'KCETAŞ',
        location: const LatLng(38.7225, 35.4870),
        description: 'Street light is out.',
        createdAt: at(9, 10),
        isDemo: true,
        stage: TrackingStage.teamAssigned,
        confirmations: 7,
        times: {
          TrackingStage.received: at(9, 10),
          TrackingStage.forwarded: at(9, 20),
          TrackingStage.teamAssigned: at(10, 5),
        },
      ),
      ReportTicket(
        id: 'CC-1038',
        problem: problemTypes[1],
        deptLabel: 'KASKİ',
        location: const LatLng(38.7240, 35.4890),
        description: 'Water is leaking onto the sidewalk.',
        createdAt: at(9, 10),
        isDemo: true,
        hasPhoto: false,
        stage: TrackingStage.completed,
        citizenStatus: 'pending',
        confirmations: 3,
        times: {
          TrackingStage.received: at(9, 10),
          TrackingStage.forwarded: at(9, 20),
          TrackingStage.teamAssigned: at(10, 5),
          TrackingStage.completed: at(12, 40),
        },
      ),
    ];
  }
}
