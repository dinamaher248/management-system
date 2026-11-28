import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'settings_shared_widgets.dart';

class AboutCard extends StatelessWidget {
  const AboutCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SCard(
      title: 'عن النظام',
      icon: Icons.info_outline_rounded,
      iconColor: const Color(0xFF00796B),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: SettingsColors.primary.withValues(alpha: .3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'نظام إدارة التوزيع والمخازن',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: SettingsColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              'Distribution ERP System',
              style: TextStyle(
                fontSize: 12,
                color: SettingsColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SettingsDivider(),
          const SizedBox(height: 14),
          const _AboutRow(label: 'الجهة / الشركة', value: 'شركة الرؤية للموارد الغذائية'),
          const _AboutRow(label: 'الإصدار', value: '1.0.0'),
          const _AboutRow(label: 'تاريخ الإصدار', value: 'يونيو 2026'),
          const _AboutRow(label: 'قاعدة البيانات', value: 'SQLite'),
          const _AboutRow(label: 'المنصة', value: 'Flutter Desktop'),
          const SizedBox(height: 14),
          const SettingsDivider(),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => launchUrl(
              Uri.parse('https://deft-stroopwafel-a855e7.netlify.app/'),
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SettingsColors.primary.withValues(alpha: .05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.support_agent_rounded,
                    color: SettingsColors.primary,
                    size: 18,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'للدعم الفني تواصل مع المطور',
                      style: TextStyle(
                        fontSize: 12,
                        color: SettingsColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final String label;
  final String value;
  const _AboutRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: SettingsColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SettingsColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
