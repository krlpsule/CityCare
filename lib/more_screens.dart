import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'citycare_screens.dart';

// ======================================================
// NEARBY REPORTS (harita + filtre + önizleme kartı)
// ======================================================
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  String? _filter; // ProblemType.key veya null (hepsi)
  String? _selectedId;

  static const _chipLabels = ['Lamp', 'Water', 'Road', 'Sidewalk'];

  Marker _marker(ReportTicket t) {
    final sel = t.id == _selectedId;
    final size = sel ? 54.0 : 44.0;
    return Marker(
      point: t.location,
      width: size,
      height: size,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => setState(() => _selectedId = t.id),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Icon(Icons.location_on, size: size, color: stageColor(t.stage)),
            Positioned(
              top: size * 0.17,
              child: Icon(
                t.problem.icon,
                size: size * 0.32,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const PageHeader(title: 'Nearby reports'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: List.generate(problemTypes.length, (i) {
              final p = problemTypes[i];
              final selected = _filter == p.key;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 3 ? 0 : 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() {
                      _filter = selected ? null : p.key;
                      _selectedId = null;
                    }),
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: selected ? kGreen : Colors.white,
                        border: Border.all(
                          color: kNavy,
                          width: selected ? 2 : 1.3,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(p.icon, size: 20, color: kNavy),
                          Text(
                            _chipLabels[i],
                            style: const TextStyle(
                              color: kNavy,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<List<ReportTicket>>(
            valueListenable: CityCareStore.instance.nearby,
            builder: (_, all, __) {
              final shown = all
                  .where((t) => _filter == null || t.problem.key == _filter)
                  .toList();
              final found = shown.where((t) => t.id == _selectedId);
              final selected = found.isNotEmpty ? found.first : null;

              return Column(
                children: [
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: kNavy, width: 1.4),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: kDefaultCenter,
                            initialZoom: 14.5,
                            onTap: (_, __) =>
                                setState(() => _selectedId = null),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.citycare.city_care',
                            ),
                            MarkerLayer(markers: shown.map(_marker).toList()),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: kNavy, width: 1.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        for (final s in TrackingStage.values)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StageDot(stage: s, reached: true, size: 20),
                              const SizedBox(width: 6),
                              Text(
                                s.label,
                                style: const TextStyle(
                                  color: kNavy,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (selected == null)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Tap a pin → report preview',
                        style: TextStyle(color: kMuted, fontSize: 12.5),
                      ),
                    )
                  else
                    _PreviewCard(ticket: selected),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final ReportTicket ticket;
  const _PreviewCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: kNavy, width: 1.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (t.isDemo) ...[const DemoChip(), const SizedBox(width: 8)],
              Expanded(
                child: Text(
                  '${t.id} • ${t.problem.oneLine}',
                  style: const TextStyle(
                    color: kNavy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              StageDot(stage: t.stage, reached: true, size: 20),
              const SizedBox(width: 8),
              Text(
                t.stage.label,
                style: const TextStyle(color: kNavy, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.groups_outlined, size: 18, color: kNavy),
              const SizedBox(width: 8),
              Text(
                '${t.confirmations + 1} confirmations',
                style: const TextStyle(color: kNavy, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GreenButton(
            label: 'View report',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ReportDetailScreen(ticket: t)),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// PROFILE & POINTS
// ======================================================
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    ApiService.loadPoints();
  }

  List<LeaderEntry> _entries(PointsInfo? info) {
    final list = <LeaderEntry>[...(info?.leaderboard ?? <LeaderEntry>[])];
    if (!list.any((e) => e.isYou)) {
      list.add(LeaderEntry('You', info?.points ?? 0, isYou: true));
    }
    if (kShowDemoData) {
      list.add(const LeaderEntry('User A', 240));
      list.add(const LeaderEntry('User B', 180));
    }
    list.sort((a, b) => b.points.compareTo(a.points));
    final top = list.take(5).toList();
    if (!top.any((e) => e.isYou)) {
      top.removeLast();
      top.add(list.firstWhere((e) => e.isYou));
    }
    return top;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const PageHeader(title: 'Profile & points'),
        Expanded(
          child: ValueListenableBuilder<PointsInfo?>(
            valueListenable: pointsNotifier,
            builder: (_, info, __) {
              final points = info?.points ?? 0;
              final level = info?.level ?? 1;
              final nextMin = info?.nextMin ?? 20;
              final nextLevel = info?.nextLevel;
              final progress = info?.progress ?? 0.0;
              final reports = info?.reports ?? 0;
              final confirmations = info?.confirmations ?? 0;
              final entries = _entries(info);

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: kGreenLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kGreen, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const CircleAvatar(
                                radius: 32,
                                backgroundColor: Colors.white,
                                child: Icon(
                                  Icons.person_outline,
                                  size: 36,
                                  color: kNavy,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Column(
                                children: [
                                  Text(
                                    '$points',
                                    style: const TextStyle(
                                      color: kNavy,
                                      fontSize: 44,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const Text(
                                    'points',
                                    style: TextStyle(
                                      color: kNavy,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Level $level',
                            style: const TextStyle(
                              color: kNavy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          '$points/$nextMin',
                          style: const TextStyle(color: kNavy, fontSize: 12.5),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 9,
                              color: kGreen,
                              backgroundColor: kGreenLight,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          nextLevel != null ? 'Level $nextLevel' : 'Max',
                          style: const TextStyle(color: kNavy, fontSize: 12.5),
                        ),
                      ],
                    ),
                    const Divider(height: 28, color: kNavy),
                    const Text(
                      'Badges',
                      style: TextStyle(
                        color: kNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _BadgeTile(
                            icon: Icons.star_outline,
                            label: 'First report',
                            earned: reports >= 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BadgeTile(
                            icon: Icons.groups_outlined,
                            label: 'Community helper',
                            earned: confirmations >= 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BadgeTile(
                            icon: Icons.shield_outlined,
                            label: 'Local hero',
                            earned: level >= 3,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 28, color: kNavy),
                    const Text(
                      'Top contributors',
                      style: TextStyle(
                        color: kNavy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: kNavy, width: 1.3),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          for (final e in entries)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: e.isYou
                                    ? kGreen.withValues(alpha: 0.4)
                                    : null,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    e.isYou
                                        ? Icons.person
                                        : Icons.emoji_events_outlined,
                                    size: 20,
                                    color: kNavy,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      e.name,
                                      style: const TextStyle(
                                        color: kNavy,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${e.points}',
                                    style: const TextStyle(
                                      color: kNavy,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: kNavy, width: 1.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'SUS usability survey',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: kNavy, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 10),
                    GreenButton(
                      label: 'Give feedback',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SusScreen()),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool earned;
  const _BadgeTile({
    required this.icon,
    required this.label,
    required this.earned,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          height: 84,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: earned ? kGreenLight : Colors.white,
            border: Border.all(color: kNavy, width: 1.3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                earned ? icon : Icons.lock_outline,
                size: 28,
                color: earned ? kNavy : kMuted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: earned ? kNavy : kMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (earned)
          const Positioned(
            right: -4,
            top: -6,
            child: CircleAvatar(
              radius: 10,
              backgroundColor: kGreen,
              child: Icon(Icons.check, size: 13, color: kNavy),
            ),
          ),
      ],
    );
  }
}

// ======================================================
// SUS QUESTIONNAIRE (10 soru, skor n8n'e gönderilir)
// ======================================================
class SusScreen extends StatefulWidget {
  const SusScreen({super.key});

  @override
  State<SusScreen> createState() => _SusScreenState();
}

class _SusScreenState extends State<SusScreen> {
  static const _questions = [
    'I think that I would like to use this system frequently.',
    'I found the system unnecessarily complex.',
    'I thought the system was easy to use.',
    'I think that I would need the support of a technical person to be able to use this system.',
    'I found the various functions in this system were well integrated.',
    'I thought there was too much inconsistency in this system.',
    'I would imagine that most people would learn to use this system very quickly.',
    'I found the system very cumbersome to use.',
    'I felt very confident using the system.',
    'I needed to learn a lot of things before I could get going with this system.',
  ];

  final List<int?> _answers = List<int?>.filled(10, null);
  int _index = 0;
  bool _submitting = false;

  Future<void> _next() async {
    if (_answers[_index] == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please select an answer first.')),
        );
      return;
    }
    if (_index < _questions.length - 1) {
      setState(() => _index++);
      return;
    }

    final answers = _answers.map((a) => a!).toList();
    final score = susScore(answers);
    setState(() => _submitting = true);
    var sent = true;
    try {
      await ApiService.submitSus(answers);
    } catch (_) {
      sent = false;
    }
    if (!mounted) return;
    setState(() => _submitting = false);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Thank you!',
          style: TextStyle(color: kNavy, fontWeight: FontWeight.w800),
        ),
        content: Text(
          sent
              ? 'Your feedback was saved.\nYour SUS score: ${score.toStringAsFixed(1)}'
              : 'Could not reach the server, so your answers were not saved.\nYour SUS score: ${score.toStringAsFixed(1)}',
          style: const TextStyle(color: kNavy),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: kNavy)),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _questions.length - 1;
    final selected = _answers[_index];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const PageHeader(title: 'SUS questionnaire', showBack: true),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: kGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Question ${_index + 1} of ${_questions.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: kNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                child: Column(
                  children: [
                    Text(
                      _questions[_index],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: kNavy,
                        fontSize: 19,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 36),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(5, (i) {
                        final v = i + 1;
                        final sel = selected == v;
                        return GestureDetector(
                          onTap: () => setState(() => _answers[_index] = v),
                          child: Column(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: sel ? kGreen : Colors.white,
                                  border: Border.all(
                                    color: kNavy,
                                    width: sel ? 2.4 : 1.5,
                                  ),
                                ),
                                child: sel
                                    ? const Icon(Icons.check, color: kNavy)
                                    : null,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$v',
                                style: const TextStyle(
                                  color: kNavy,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Strongly\ndisagree',
                          style: TextStyle(color: kNavy, fontSize: 12),
                        ),
                        Text(
                          'Strongly\nagree',
                          textAlign: TextAlign.right,
                          style: TextStyle(color: kNavy, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: kNavy, width: 1.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '10 questions • about 2 minutes',
                        style: TextStyle(color: kNavy, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  GreenButton(
                    label: _submitting
                        ? 'Sending...'
                        : last
                        ? 'Finish'
                        : 'Next',
                    onTap: _submitting ? null : _next,
                  ),
                  if (_index > 0)
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _index--),
                      child: const Text(
                        'Previous',
                        style: TextStyle(color: kNavy),
                      ),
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
