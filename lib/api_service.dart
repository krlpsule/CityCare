import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'citycare_screens.dart' show kGreen, kGreenLight, kNavy;

// Android emülatör için bilgisayarın localhost adresi: 10.0.2.2
// Gerçek telefonda: bilgisayarın yerel IP'si, örn. http://192.168.1.20:5678/webhook
const String kBaseUrl = 'http://10.0.2.2:5678/webhook';

// ---------- Modeller ----------
class SubmitResult {
  final bool ok;
  final String status; // new | duplicate | invalid
  final String message;
  final int pointsEarned;

  SubmitResult(this.ok, this.status, this.message, this.pointsEarned);

  factory SubmitResult.fromJson(Map<String, dynamic> j, int httpCode) {
    return SubmitResult(
      httpCode == 200,
      (j['status'] ?? 'error').toString(),
      (j['message'] ?? 'Unexpected response.').toString(),
      (j['pointsEarned'] ?? 0) as int,
    );
  }
}

class PointsInfo {
  final int points;
  final int reports;
  final String level;
  final String? nextLevel;
  final int pointsToNext;
  final double progress;

  PointsInfo({
    required this.points,
    required this.reports,
    required this.level,
    required this.nextLevel,
    required this.pointsToNext,
    required this.progress,
  });

  factory PointsInfo.fromJson(Map<String, dynamic> j) => PointsInfo(
    points: (j['points'] ?? 0) as int,
    reports: (j['reports'] ?? 0) as int,
    level: (j['level'] ?? 'Starter').toString(),
    nextLevel: j['nextLevel']?.toString(),
    pointsToNext: (j['pointsToNext'] ?? 0) as int,
    progress: ((j['progress'] ?? 0) as num).toDouble().clamp(0.0, 1.0),
  );
}

// Puan kartı bu değeri dinler; gönderimden sonra otomatik güncellenir.
final ValueNotifier<PointsInfo?> pointsNotifier = ValueNotifier(null);

// ---------- API ----------
class ApiService {
  // Cihaza özel rastgele kullanıcı kimliği (bir kez oluşturulur)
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

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final result = SubmitResult.fromJson(data, res.statusCode);
    if (result.ok) await loadPoints();
    return result;
  }

  static Future<void> loadPoints() async {
    try {
      final uid = await userId();
      final res = await http
          .get(Uri.parse('$kBaseUrl/points?userId=$uid'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        pointsNotifier.value = PointsInfo.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      // Sunucu kapalıysa sessizce geç; kart 0 puan gösterir.
    }
  }
}

// ---------- Puan kartı (ana ekranda gösterilir) ----------
class PointsCard extends StatefulWidget {
  const PointsCard({super.key});

  @override
  State<PointsCard> createState() => _PointsCardState();
}

class _PointsCardState extends State<PointsCard> {
  @override
  void initState() {
    super.initState();
    ApiService.loadPoints();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PointsInfo?>(
      valueListenable: pointsNotifier,
      builder: (context, info, _) {
        final points = info?.points ?? 0;
        final level = info?.level ?? 'Starter';
        final reports = info?.reports ?? 0;
        final progress = info?.progress ?? 0.0;
        final toNext = info?.pointsToNext ?? 20;
        final nextLevel = info?.nextLevel;

        return Container(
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
                  const Text(
                    'Your contribution',
                    style: TextStyle(color: kNavy, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  Text(
                    '$points pts',
                    style: const TextStyle(
                      color: kNavy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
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
                    ? '$level  •  $reports reports  •  Top level!'
                    : '$level  •  $reports reports  •  $toNext pts to ${nextLevel ?? 'Helper'}',
                style: const TextStyle(color: kNavy, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}
