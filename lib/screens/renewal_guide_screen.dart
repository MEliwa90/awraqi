import 'package:flutter/material.dart';

import '../data/renewal_guide.dart';
import '../theme.dart';

/// «روح فين وخد معاك إيه»: مكان التجديد، الأوراق، المدة، والرسوم التقريبية.
class RenewalGuideScreen extends StatelessWidget {
  const RenewalGuideScreen({super.key, required this.guide});
  final RenewalGuide guide;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('روح فين وخد معاك إيه'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
          children: <Widget>[
            Text(guide.title, style: T.h2.copyWith(fontSize: 25)),
            const SizedBox(height: 6),
            Text('آخر تحديث للمعلومات: ${_date(guide.verifiedOn)}', style: T.small),
            const SizedBox(height: 18),
            _section(
              icon: Icons.place_outlined,
              title: 'تروح فين',
              child: Text(guide.place, style: T.body),
            ),
            const SizedBox(height: 12),
            _section(
              icon: Icons.description_outlined,
              title: 'خد معاك إيه',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < guide.papers.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: i == guide.papers.length - 1 ? 0 : 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            margin: const EdgeInsets.only(top: 3),
                            width: 20,
                            height: 20,
                            decoration: const BoxDecoration(color: C.cream, shape: BoxShape.circle),
                            child: Center(
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  fontFamily: 'PlexArabic',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: C.navy,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(guide.papers[i], style: T.body)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _section(
              icon: Icons.schedule_outlined,
              title: 'بتاخد وقت قد إيه',
              child: Text(guide.duration, style: T.body),
            ),
            const SizedBox(height: 12),
            _section(
              icon: Icons.payments_outlined,
              title: 'الرسوم',
              badge: guide.feeVerified ? 'تقديري وبتاريخ' : 'اتأكد من الرقم الرسمي',
              child: Text(guide.fee, style: T.body),
            ),
            if (guide.notes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              _section(
                icon: Icons.info_outline,
                title: 'خد بالك',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final String n in guide.notes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Padding(
                              padding: EdgeInsets.only(top: 7, left: 8),
                              child: Icon(Icons.circle, size: 6, color: C.inkSoft),
                            ),
                            Expanded(child: Text(n, style: T.body)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.cream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: C.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text('المصدر', style: T.small.copyWith(fontWeight: FontWeight.w600)),
                      ),
                      Text(
                        'آخر تحديث: ${_date(guide.verifiedOn)}',
                        style: T.small.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(guide.sourceName, style: T.body.copyWith(fontSize: 15)),
                  if (guide.sourceUrl.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      guide.sourceUrl,
                      style: T.small.copyWith(color: C.navy, fontSize: 12.5),
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'المعلومات دي إرشادية، والرسوم والمستندات بتتغير. اتأكد من الجهة قبل ما تروح.',
              style: T.small,
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required Widget child,
    String? badge,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: C.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: T.h3.copyWith(fontSize: 16.5)),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: C.cream,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: T.small.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  static String _date(DateTime d) {
    const List<String> months = <String>[
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}
