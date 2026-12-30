import 'package:flutter/material.dart';

import 'widgets/about_card.dart';
import 'widgets/backup_card.dart';
import 'widgets/company_info_card.dart';
import 'widgets/settings_shared_widgets.dart';
import 'widgets/system_card.dart';
import 'widgets/users_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: _SettingsBody(),
    );
  }
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SettingsColors.bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SettingsHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        CompanyInfoCard(),
                        SizedBox(height: 20),
                        BackupCard(),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        SystemCard(),
                        SizedBox(height: 20),
                        UsersCard(),
                        SizedBox(height: 20),
                        AboutCard(),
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
