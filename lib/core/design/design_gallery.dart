import 'package:flutter/material.dart';

import 'design.dart';

/// Developer-only preview of every design-system component.
/// Run with: flutter run -d windows --dart-define=DESIGN_GALLERY=true
class DesignGallery extends StatefulWidget {
  const DesignGallery({super.key});

  @override
  State<DesignGallery> createState() => _DesignGalleryState();
}

class _DesignGalleryState extends State<DesignGallery> {
  AppPage _page = AppPage.purchases;

  static final _rows = List.generate(
    40,
    (i) => (
      name: 'صنف ${i + 1}',
      qty: 10.0 + i * 1.25,
      amount: 1000.0 * (i + 1) + 0.5 * i,
      status: PaymentStatus.values[i % 3],
    ),
  );

  void _openForm() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppFormScreen(
          title: 'فاتورة شراء',
          onSave: () => Navigator.of(context).pop(),
          fields: [
            AppDropdownField<int>(
              label: 'المورد',
              items: const {1: 'أجياد', 2: 'الطازج'},
              onChanged: (_) {},
            ),
            AppDropdownField<int>(
              label: 'الأصناف',
              items: const {1: 'بطاطس', 2: 'كاتشب'},
              onChanged: (_) {},
            ),
            const AppTextField(label: 'عدد الكراتين', isNumber: true),
            const AppTextField(label: 'السعر', isNumber: true),
            AppDropdownField<int>(
              label: 'المخزن',
              items: const {1: 'Big Hub', 2: 'Car Hub'},
              onChanged: (_) {},
            ),
            const AppTextField(label: 'ملاحظات'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // First child of an RTL Row sits on the right: sidebar on the right.
          AppSidebar(
            selected: _page,
            onSelect: (p) => setState(() => _page = p),
            onOpenSettings: () {},
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: _page.label,
                    onAdd: _openForm,
                    secondaryActions: [
                      SecondaryButton(label: 'تصدير', onPressed: () {}),
                    ],
                  ),
                  const SizedBox(height: AppTokens.s2),
                  Row(
                    children: [
                      Expanded(
                        child: NumberCard(
                          title: 'مبيعات اليوم',
                          value: Fmt.money(35000),
                          valueColor: AppTokens.success,
                        ),
                      ),
                      const SizedBox(width: AppTokens.s2),
                      Expanded(
                        child: NumberCard(
                          title: 'مستحقات',
                          value: Fmt.money(217552.25),
                          valueColor: AppTokens.secondary,
                        ),
                      ),
                      const SizedBox(width: AppTokens.s2),
                      Expanded(
                        child: NumberCard(
                          title: 'ديون الموردين',
                          value: Fmt.money(138485),
                          valueColor: AppTokens.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.s2),
                  Expanded(
                    child: SimpleTable<({String name, double qty, double amount, PaymentStatus status})>(
                      rows: _rows,
                      columns: [
                        TableColumnDef(
                          title: 'الأصناف',
                          flex: 3,
                          cell: (_, r) => Text(r.name, style: AppType.body),
                        ),
                        TableColumnDef(
                          title: 'الكمية',
                          cell: (_, r) => Text(Fmt.qty(r.qty), style: AppType.body),
                        ),
                        TableColumnDef(
                          title: 'المبلغ',
                          cell: (_, r) => Text(Fmt.money(r.amount), style: AppType.bodyBold),
                        ),
                        TableColumnDef(
                          title: 'الحالة',
                          cell: (_, r) => Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: StatusBadge(r.status),
                          ),
                        ),
                      ],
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
