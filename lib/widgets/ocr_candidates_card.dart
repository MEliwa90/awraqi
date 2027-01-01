import 'package:flutter/material.dart';

import '../theme.dart';
import '../util/date_parse.dart';
import '../util/dates.dart';

/// كارت التواريخ اللي اتقرت من الصورة: كل تاريخ زرار، وأقرب واحد معلّم.
class OcrCandidatesCard extends StatelessWidget {
  const OcrCandidatesCard({
    super.key,
    required this.candidates,
    required this.selected,
    required this.onPick,
  });

  final List<DateCandidate> candidates;
  final DateTime? selected;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.gold.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.auto_awesome_outlined, size: 20, color: C.gold),
              const SizedBox(width: 8),
              Expanded(child: Text('لقينا التواريخ دي في الصورة', style: T.label)),
            ],
          ),
          const SizedBox(height: 4),
          Text('دوس على التاريخ اللي هو تاريخ انتهاء المستند.', style: T.small.copyWith(fontSize: 14)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: candidates.map((DateCandidate c) => _chip(c)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _chip(DateCandidate c) {
    final bool isSelected = selected != null &&
        selected!.year == c.date.year &&
        selected!.month == c.date.month &&
        selected!.day == c.date.day;
    return InkWell(
      onTap: () => onPick(c.date),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? C.navy : C.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? C.navy : (c.likely ? C.gold : C.line),
            width: c.likely && !isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  arabicDate(c.date),
                  style: TextStyle(
                    fontFamily: 'PlexArabic',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? C.cream : C.ink,
                  ),
                ),
                if (c.likely) ...<Widget>[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: C.gold,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'الأقرب',
                      style: TextStyle(fontFamily: 'PlexArabic', fontSize: 11, fontWeight: FontWeight.w600, color: C.navy),
                    ),
                  ),
                ],
                if (isSelected) ...<Widget>[
                  const SizedBox(width: 6),
                  const Icon(Icons.check_circle, size: 16, color: C.cream),
                ],
              ],
            ),
            const SizedBox(height: 3),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(
                c.raw,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'PlexArabic',
                  fontSize: 12.5,
                  color: isSelected ? C.cream.withValues(alpha: 0.8) : C.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
