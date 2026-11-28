import 'package:flutter/material.dart';
import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;
import 'settings_shared_widgets.dart';

class SystemCard extends StatefulWidget {
  const SystemCard({super.key});
  @override
  State<SystemCard> createState() => _SystemCardState();
}

class _SystemCardState extends State<SystemCard> {
  String _language = 'ar';
  String _theme = 'light';

  @override
  Widget build(BuildContext context) {
    return SCard(
      title: 'إعدادات النظام',
      icon: Icons.tune_rounded,
      iconColor: const Color(0xFF6A1B9A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('اللغة'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: LangOption(
                  flag: '🇸🇦',
                  label: 'العربية',
                  value: 'ar',
                  selected: _language == 'ar',
                  onTap: () => setState(() => _language = 'ar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LangOption(
                  flag: '🇺🇸',
                  label: 'English',
                  value: 'en',
                  selected: _language == 'en',
                  onTap: () => setState(() => _language = 'en'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SettingsDivider(),
          const SizedBox(height: 16),
          const SectionLabel('المظهر'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ThemeOption(
                  icon: Icons.light_mode_rounded,
                  label: 'فاتح',
                  value: 'light',
                  selected: _theme == 'light',
                  onTap: () => setState(() => _theme = 'light'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ThemeOption(
                  icon: Icons.dark_mode_rounded,
                  label: 'داكن',
                  value: 'dark',
                  selected: _theme == 'dark',
                  onTap: () => setState(() => _theme = 'dark'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SettingsDivider(),
          const SizedBox(height: 16),
          const SectionLabel('قاعدة البيانات'),
          const SizedBox(height: 10),
          const DbInfoRow(),
        ],
      ),
    );
  }
}

class DbInfoRow extends StatefulWidget {
  const DbInfoRow({super.key});

  @override
  State<DbInfoRow> createState() => _DbInfoRowState();
}

class _DbInfoRowState extends State<DbInfoRow> {
  String _dbSize = '...';
  int _customerCount = 0;
  int _invoiceCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = di.sl<DatabaseService>();
      final custs = await db.query('SELECT COUNT(*) as c FROM customers');
      final invs = await db.query('SELECT COUNT(*) as c FROM invoices');
      if (mounted) {
        setState(() {
          _customerCount = (custs.first['c'] as int?) ?? 0;
          _invoiceCount = (invs.first['c'] as int?) ?? 0;
          _dbSize = db.dbName;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SettingsColors.divider),
      ),
      child: Column(
        children: [
          _DbRow(
            icon: Icons.storage,
            label: 'ملف قاعدة البيانات',
            value: _dbSize,
          ),
          const Divider(height: 12),
          _DbRow(
            icon: Icons.people,
            label: 'إجمالي العملاء',
            value: '$_customerCount عميل',
          ),
          const Divider(height: 12),
          _DbRow(
            icon: Icons.receipt_long,
            label: 'إجمالي الفواتير',
            value: '$_invoiceCount فاتورة',
          ),
        ],
      ),
    );
  }
}

class _DbRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DbRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: SettingsColors.textSecondary),
          const SizedBox(width: 8),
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
