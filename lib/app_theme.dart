import 'package:flutter/material.dart';

import 'api_service.dart';

const kGreen = Color(0xFF8DB36F);
const kGreenLight = Color(0xFFDCEBD1);
const kNavy = Color(0xFF2F4858);
const kMuted = Color(0xFF6B7C85);
const kAmber = Color(0xFFF0A93B);
const kBlue = Color(0xFF4A90D9);

// ---------- Stage visuals (renk + sembol + yazı) ----------
IconData stageIcon(TrackingStage s) => switch (s) {
  TrackingStage.received => Icons.mail_outline,
  TrackingStage.forwarded => Icons.arrow_forward,
  TrackingStage.teamAssigned => Icons.person_outline,
  TrackingStage.completed => Icons.check,
};

Color stageColor(TrackingStage s) => switch (s) {
  TrackingStage.received => kNavy,
  TrackingStage.forwarded => kAmber,
  TrackingStage.teamAssigned => kBlue,
  TrackingStage.completed => kGreen,
};

String formatStamp(DateTime d, {bool withDate = false}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return withDate ? '${d.day} ${months[d.month - 1]} $hh:$mm' : '$hh:$mm';
}

// ---------- Small widgets ----------
class TitleChip extends StatelessWidget {
  final String text;
  const TitleChip(this.text, {super.key});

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

class DemoChip extends StatelessWidget {
  const DemoChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: kGreen,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Demo',
        style: TextStyle(
          color: kNavy,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String title;
  final bool showBack;
  const PageHeader({super.key, required this.title, this.showBack = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              icon: const Icon(Icons.arrow_back, color: kNavy),
              onPressed: () => Navigator.maybePop(context),
            )
          else
            const SizedBox(width: 12),
          TitleChip(title),
          const Spacer(),
          if (kShowDemoData) const DemoChip(),
        ],
      ),
    );
  }
}

class GreenButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const GreenButton({super.key, required this.label, required this.onTap});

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
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class NavyOutlinedButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color borderColor;
  final VoidCallback? onTap;

  const NavyOutlinedButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.borderColor = kNavy,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: const TextStyle(
        color: kNavy,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: icon == null
          ? OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: borderColor, width: 1.5),
                shape: shape,
              ),
              child: text,
            )
          : OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icon, color: kNavy),
              label: text,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: borderColor, width: 1.5),
                shape: shape,
              ),
            ),
    );
  }
}

class StageDot extends StatelessWidget {
  final TrackingStage stage;
  final bool reached;
  final double size;
  const StageDot({
    super.key,
    required this.stage,
    required this.reached,
    this.size = 26,
  });

  @override
  Widget build(BuildContext context) {
    final c = stageColor(stage);
    final solid = reached && stage == TrackingStage.completed;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: solid
            ? kGreen
            : reached
            ? c.withValues(alpha: 0.25)
            : Colors.white,
        border: Border.all(
          color: reached ? c : Colors.grey.shade400,
          width: 1.6,
        ),
      ),
      child: Icon(
        stageIcon(stage),
        size: size * 0.55,
        color: reached ? kNavy : Colors.grey.shade500,
      ),
    );
  }
}

/// Dikey 4 aşamalı zaman çizelgesi (çizimlerdeki kart ve detay ekranı)
class StageTimeline extends StatelessWidget {
  final ReportTicket ticket;
  final bool detailed;
  const StageTimeline({super.key, required this.ticket, this.detailed = false});

  @override
  Widget build(BuildContext context) {
    final cur = ticket.stage.index;
    final rows = <Widget>[];

    for (final s in TrackingStage.values) {
      final reached = s.index <= cur;
      final isCurrent = s.index == cur;

      if (s.index > 0) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Container(
              width: 2,
              height: 8,
              color: s.index <= cur ? kGreen : Colors.grey.shade300,
            ),
          ),
        );
      }

      String? trailing;
      if (reached && ticket.times[s] != null) {
        trailing = formatStamp(ticket.times[s]!, withDate: detailed);
      } else if (!reached && s == TrackingStage.completed) {
        trailing = 'Pending';
      }
      if (isCurrent && ticket.awaitingConfirmation && !detailed) {
        trailing = 'Awaiting citizen\nconfirmation';
      }

      rows.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: isCurrent ? kGreen.withValues(alpha: 0.35) : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              StageDot(stage: s, reached: reached),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.label,
                  style: TextStyle(
                    color: reached ? kNavy : kMuted,
                    fontSize: 13,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing,
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: kMuted, fontSize: 11),
                ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String chip;
  final String body;
  final String? buttonLabel;
  final VoidCallback? onButton;

  const EmptyState({
    super.key,
    required this.icon,
    required this.chip,
    required this.body,
    this.buttonLabel,
    this.onButton,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: kNavy, width: 1.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: kNavy),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: kGreenLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              chip,
              style: const TextStyle(
                color: kNavy,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: kNavy, fontSize: 13),
          ),
          if (buttonLabel != null) ...[
            const SizedBox(height: 16),
            GreenButton(label: buttonLabel!, onTap: onButton),
          ],
        ],
      ),
    );
  }
}
