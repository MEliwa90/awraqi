import 'package:flutter/material.dart';

import '../data/store.dart';
import '../services/reminders.dart';
import '../theme.dart';
import 'templates_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    await Reminders.requestNotifications();
    if (!mounted) return;
    await _askBattery();
    Store.prefs['onboarded'] = true;
    await Store.savePrefs();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (BuildContext context) => const TemplatesScreen(firstRun: true)),
    );
  }

  Future<void> _askBattery() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('عشان التنبيه يوصل في معاده'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'سامسونج (وباقي الموبايلات) بتحاول توقف التطبيقات اللي مش بتتفتح كتير، وممكن تأخر التنبيه أو تمنعه خالص.',
              style: T.body,
            ),
            SizedBox(height: 12),
            Text(
              'لو سمحت لأوراقي إنه يشتغل في الخلفية، التنبيه هيوصل في معاده بالظبط — حتى لو الموبايل مقفول.',
              style: T.body,
            ),
            SizedBox(height: 12),
            Text('هتلاقي شاشة فيها اختيار «اسمح» أو «Allow».', style: T.small),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('بعدين'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
            onPressed: () {
              Navigator.of(ctx).pop();
              Reminders.requestBattery();
            },
            child: const Text('اسمح'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.cream,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
              decoration: const BoxDecoration(
                color: C.navy,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: C.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.folder_shared_outlined, color: C.gold, size: 34),
                  ),
                  const SizedBox(height: 18),
                  const Text('أوراقي', style: T.h1),
                  const SizedBox(height: 6),
                  Text(
                    'خزنة مستندات العيلة وتنبيهات الانتهاء',
                    style: T.body.copyWith(color: C.cream.withValues(alpha: 0.82)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                children: const <Widget>[
                  _Feature(icon: Icons.photo_camera_outlined, title: 'صوّر ورقتك مرة واحدة', text: 'بطاقة، رخصة، عقد، تأمين، شهادة... صوّرها وخليها في مكان واحد.'),
                  SizedBox(height: 18),
                  _Feature(icon: Icons.notifications_active_outlined, title: 'هنفكرك قبل ما تنتهي', text: 'تنبيه قبل الانتهاء بشهر، بأسبوع، بيوم، ويوم الانتهاء نفسه.'),
                  SizedBox(height: 18),
                  _Feature(icon: Icons.search_outlined, title: 'تلاقي أي ورقة في ثانية', text: 'دوّر بالاسم أو بصاحب الورقة أو بنوعها.'),
                  SizedBox(height: 26),
                  _PrivacyCard(),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: C.cream,
                border: Border(top: BorderSide(color: C.line)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                children: <Widget>[
                  FilledButton(
                    onPressed: _busy ? null : _start,
                    child: const Text('يلا نبدأ'),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'هنطلب منك السماح بالتنبيهات عشان نقدر نفكرك.',
                    style: T.small,
                    textAlign: TextAlign.center,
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

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _Feature({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.line),
          ),
          child: Icon(icon, color: C.navy, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: T.h3),
              const SizedBox(height: 4),
              Text(text, style: T.small.copyWith(fontSize: 15.5, color: C.inkSoft)),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.lock_outline, color: C.gold, size: 24),
              const SizedBox(width: 10),
              Text('بياناتك على موبايلك بس', style: T.h3.copyWith(color: C.cream)),
            ],
          ),
          const SizedBox(height: 12),
          _line('مفيش إنترنت خالص: التطبيق مش بيبعت ولا بيجيب أي حاجة من أي مكان.'),
          _line('مفيش حساب، مفيش تسجيل، مفيش إعلانات، ومفيش تتبع.'),
          _line('الصور محفوظة جوه التطبيق نفسه، مش في معرض صور الموبايل.'),
          _line('لو مسحت التطبيق، كل حاجة تتمسح معاه — خلي بالك.'),
        ],
      ),
    );
  }

  Widget _line(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: 7, left: 8),
              child: Icon(Icons.circle, size: 6, color: C.gold),
            ),
            Expanded(
              child: Text(s, style: T.small.copyWith(color: C.cream.withValues(alpha: 0.86), fontSize: 15)),
            ),
          ],
        ),
      );
}
