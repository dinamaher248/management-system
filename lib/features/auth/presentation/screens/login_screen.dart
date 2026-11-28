import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:ui' as ui;

import '../../../../core/di/injection.dart' as di;
import '../cubit/auth_cubit.dart';
import 'widgets/brand_panel.dart';
import 'widgets/login_card.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<AuthCubit>(),
      child: const Directionality(
        textDirection: ui.TextDirection.rtl,
        child: _LoginShell(),
      ),
    );
  }
}

class _LoginShell extends StatelessWidget {
  const _LoginShell();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LoginColors.bg,
      body: Row(
        children: [
          // ── اليسار: لوحة العلامة التجارية ─────────────────────────────
          const Expanded(flex: 5, child: BrandPanel()),
          // ── اليمين: نموذج تسجيل الدخول ────────────────────────────────
          Expanded(
            flex: 4,
            child: Container(
              color: const Color(0xFFF4F7FC),
              child: const Center(child: LoginCard()),
            ),
          ),
        ],
      ),
    );
  }
}
