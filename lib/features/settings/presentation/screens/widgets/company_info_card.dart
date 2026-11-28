import 'package:flutter/material.dart';
import '../../../../../core/database/database_service.dart';
import '../../../../../core/di/injection.dart' as di;
import 'settings_shared_widgets.dart';

class CompanyInfoCard extends StatefulWidget {
  const CompanyInfoCard({super.key});
  @override
  State<CompanyInfoCard> createState() => _CompanyInfoCardState();
}

class _CompanyInfoCardState extends State<CompanyInfoCard> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = di.sl<DatabaseService>();
      final rows = await db.query('SELECT * FROM settings LIMIT 1');
      if (rows.isNotEmpty) {
        final r = rows.first;
        _nameCtrl.text = r['company_name'] as String? ?? '';
        _phoneCtrl.text = r['phone'] as String? ?? '';
        _addressCtrl.text = r['address'] as String? ?? '';
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final db = di.sl<DatabaseService>();
      await db.update(
        'settings',
        {
          'company_name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'address': _addressCtrl.text.trim(),
        },
        '1 = 1',
        [],
      );
      setState(() {
        _saved = true;
        _saving = false;
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _saved = false);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: SettingsColors.danger,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SCard(
      title: 'بيانات الشركة',
      icon: Icons.business_rounded,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SettingsField(
                        controller: _nameCtrl,
                        label: 'اسم الشركة',
                        icon: Icons.business_outlined,
                        hint: 'أدخل اسم الشركة',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SettingsField(
                        controller: _phoneCtrl,
                        label: 'رقم الهاتف',
                        icon: Icons.phone_outlined,
                        hint: '01x xxxx xxxx',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SettingsField(
                  controller: _addressCtrl,
                  label: 'العنوان',
                  icon: Icons.location_on_outlined,
                  hint: 'المدينة، الحي، الشارع',
                ),
                const SizedBox(height: 16),
                SettingsField(
                  controller: _notesCtrl,
                  label: 'ملاحظات',
                  icon: Icons.notes_outlined,
                  hint: 'ملاحظات إضافية...',
                  maxLines: 3,
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _saved
                        ? Container(
                            key: const ValueKey('saved'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: SettingsColors.success.withOpacity(.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: SettingsColors.success.withOpacity(.3),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: SettingsColors.success,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'تم الحفظ بنجاح',
                                  style: TextStyle(
                                    color: SettingsColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ElevatedButton.icon(
                            key: const ValueKey('save'),
                            onPressed: _saving ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_rounded, size: 18),
                            label: Text(
                              _saving ? 'جاري الحفظ...' : 'حفظ البيانات',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SettingsColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
