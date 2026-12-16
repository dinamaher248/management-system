import 'package:flutter/material.dart';

class TrialConfig {
  // ← غيري التاريخ ده قبل كل تسليم
  static final DateTime expiryDate = DateTime(2026, 12, 5);

  static bool get isExpired {
    final now = DateTime.now();
    final buildDate = DateTime(2026, 11, 30);
    if (now.isBefore(buildDate)) return true;
    return now.isAfter(expiryDate);
  }

  static int get daysLeft => expiryDate.difference(DateTime.now()).inDays;
}

class TrialExpiredScreen extends StatelessWidget {
  const TrialExpiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xff0D47A1),
        body: Center(
          child: Container(
            width: 420,
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_clock,
                  size: 72,
                  color: Color(0xff1565C0),
                ),
                const SizedBox(height: 24),
                const Text(
                  'انتهت النسخة التجريبية',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff1E293B),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'تواصل معنا للحصول على النسخة الكاملة',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Color(0xff64748B)),
                ),
                const SizedBox(height: 32),
                // ← حطي رقمك هنا
                _ContactRow(icon: Icons.phone, text: '01205748793'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _ContactRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xff1565C0), size: 20),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xff1565C0),
          ),
        ),
      ],
    );
  }
}
