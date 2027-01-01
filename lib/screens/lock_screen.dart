import 'package:flutter/material.dart';

import '../services/biometrics.dart';
import '../theme.dart';

/// شاشة القفل: بتغطي التطبيق كله لحد ما يتفتح بالبصمة أو برقم الموبايل.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked, this.autoPrompt = true});
  final VoidCallback onUnlocked;

  /// بيفتح البصمة أول ما الشاشة تظهر (في الاختبارات بنقفلها).
  final bool autoPrompt;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    if (widget.autoPrompt) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    // لو النظام ما ردّش (شاشة معلقة) منسيبش الزر بيلف للأبد.
    final bool ok = await Biometrics.authenticate(reason: 'افتح أوراقي')
        .timeout(const Duration(seconds: 60), onTimeout: () => false);
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      setState(() {
        _busy = false;
        _message = 'مفتحش. جرّب تاني.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        color: C.navy,
        child: SafeArea(
          child: Column(
            children: <Widget>[
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: C.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.lock_outline, color: C.gold, size: 44),
              ),
              const SizedBox(height: 22),
              const Text('أوراقي مقفول', style: TextStyle(fontFamily: 'PlexArabic', fontSize: 26, fontWeight: FontWeight.w700, color: C.cream)),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'افتح ببصمة إيدك، أو برقم/نمط الموبايل.',
                  textAlign: TextAlign.center,
                  style: T.body.copyWith(color: C.cream.withValues(alpha: 0.8)),
                ),
              ),
              if (_message != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(_message!, style: T.small.copyWith(color: C.gold)),
              ],
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: C.gold,
                      foregroundColor: C.navy,
                      minimumSize: const Size.fromHeight(58),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _unlock,
                    child: _busy
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: C.navy),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const <Widget>[
                              Icon(Icons.fingerprint, size: 26),
                              SizedBox(width: 8),
                              Text('افتح', style: TextStyle(fontFamily: 'PlexArabic', fontSize: 19, fontWeight: FontWeight.w700)),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
