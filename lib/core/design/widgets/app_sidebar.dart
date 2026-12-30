import 'package:flutter/material.dart';

import '../app_tokens.dart';

/// The app's pages: the five work pages, then invoices & accounts last.
enum AppPage { purchases, sales, customers, inventory, expenses, accounts }

extension AppPageInfo on AppPage {
  String get label => switch (this) {
        AppPage.purchases => 'المشتريات',
        AppPage.sales => 'المبيعات',
        AppPage.customers => 'العملاء',
        AppPage.inventory => 'المخزون',
        AppPage.expenses => 'المصروفات',
        AppPage.accounts => 'الفواتير والحسابات',
      };

  IconData get icon => switch (this) {
        AppPage.purchases => Icons.shopping_cart_outlined,
        AppPage.sales => Icons.receipt_long_outlined,
        AppPage.customers => Icons.people_outline,
        AppPage.inventory => Icons.inventory_2_outlined,
        AppPage.expenses => Icons.account_balance_wallet_outlined,
        AppPage.accounts => Icons.print_outlined,
      };
}

/// Component 6: sidebar with the pages (icon + word) and a small settings
/// gear at the bottom (settings is not a page).
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onOpenSettings,
    this.onHome,
    this.companyName = 'شركة الرؤية',
    this.userName,
    this.roleLabel,
    this.onLogout,
  });

  final AppPage? selected;
  final ValueChanged<AppPage> onSelect;
  final VoidCallback onOpenSettings;

  /// Tapping the company name opens the dashboard (home), which is not one of
  /// the five pages. It is highlighted while [selected] is null.
  final VoidCallback? onHome;
  final String companyName;

  /// Who is signed in, shown at the bottom of the sidebar with their role so
  /// the user always knows which kind of account they are working in.
  final String? userName;
  final String? roleLabel;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: AppTokens.primary,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTokens.s1),
              child: Material(
                color: onHome != null && selected == null
                    ? Colors.white.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: AppTokens.borderRadius,
                child: InkWell(
                  borderRadius: AppTokens.borderRadius,
                  onTap: onHome,
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.s2),
                    child: Text(
                      companyName,
                      style: AppType.title.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            for (final page in AppPage.values)
              _SidebarItem(
                page: page,
                selected: page == selected,
                onTap: () => onSelect(page),
              ),
            const Spacer(),
            if (userName != null && userName!.isNotEmpty)
              _SignedInUser(
                userName: userName!,
                roleLabel: roleLabel ?? '',
                onLogout: onLogout,
              ),
            const Divider(color: Colors.white24),
            Padding(
              padding: const EdgeInsets.all(AppTokens.s1),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(
                  tooltip: 'الإعدادات',
                  icon: const Icon(Icons.settings_outlined, color: Colors.white),
                  onPressed: onOpenSettings,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.page,
    required this.selected,
    required this.onTap,
  });

  final AppPage page;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s1, vertical: 4),
      child: Material(
        color: selected ? Colors.white.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: AppTokens.borderRadius,
        child: InkWell(
          borderRadius: AppTokens.borderRadius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.s2,
              vertical: 12,
            ),
            child: Row(
              children: [
                Icon(page.icon, color: Colors.white, size: 22),
                const SizedBox(width: 12),
                Text(
                  page.label,
                  style: (selected ? AppType.bodyBold : AppType.body)
                      .copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// The signed-in user and their role, at the bottom of the sidebar.
class _SignedInUser extends StatelessWidget {
  const _SignedInUser({
    required this.userName,
    required this.roleLabel,
    this.onLogout,
  });

  final String userName;
  final String roleLabel;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.s1, vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.person_outline, color: Colors.white70, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  userName,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.bodyBold.copyWith(color: Colors.white),
                ),
                Text(
                  roleLabel,
                  style: AppType.secondary.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          if (onLogout != null)
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout, color: Colors.white70, size: 18),
              onPressed: onLogout,
            ),
        ],
      ),
    );
  }
}
