import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../../core/routing/app_route.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/auth_state.dart';
import 'brand_panel.dart'; // for LoginColors

class LoginCard extends StatefulWidget {
  const LoginCard({super.key});

  @override
  State<LoginCard> createState() => _LoginCardState();
}

class _LoginCardState extends State<LoginCard>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _remember = false;
  late AnimationController _shakeCtrl;
  late Animation<double> _shake;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shake = Tween(begin: 0.0, end: 1.0).animate(_shakeCtrl);
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _triggerShake() {
    _shakeCtrl.reset();
    _shakeCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE، d MMMM y', 'ar').format(now);

    return AnimatedBuilder(
      animation: _shake,
      builder: (_, child) {
        final dx =
            math.sin(_shake.value * math.pi * 8) *
            (_shake.value < 0.5 ? 8 : 8 * (1 - _shake.value) * 2);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: LoginColors.blue.withOpacity(.1),
              blurRadius: 60,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state is AuthAuthenticated) {
              Navigator.of(context).pushReplacementNamed(AppRouter.dashboard);
            } else if (state is AuthError) {
              _triggerShake();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        state.message == 'Invalid username or password'
                            ? 'اسم المستخدم أو كلمة المرور غير صحيحة'
                            : state.message,
                      ),
                    ],
                  ),
                  backgroundColor: Colors.red.shade700,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            }
          },
          builder: (context, state) {
            final isLoading = state is AuthLoading;
            final isSuccess = state is AuthAuthenticated;

            return Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── التاريخ ────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: LoginColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 11,
                            color: LoginColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── العنوان ────────────────────────────────────────
                  Text(
                    isSuccess ? 'جاري التحميل...' : 'مرحباً بك 👋',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: LoginColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'سجّل دخولك للمتابعة',
                    style: TextStyle(
                      fontSize: 14,
                      color: LoginColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 36),

                  // ── حقل اسم المستخدم ───────────────────────────────
                  const _FieldLabel(label: 'اسم المستخدم'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _userCtrl,
                    enabled: !isLoading,
                    style: const TextStyle(
                      fontSize: 14,
                      color: LoginColors.textPrimary,
                    ),
                    decoration: _inputDeco(
                      hint: 'أدخل اسم المستخدم',
                      icon: Icons.person_outline_rounded,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'يرجى إدخال اسم المستخدم'
                        : null,
                  ),

                  const SizedBox(height: 20),

                  // ── حقل كلمة المرور ────────────────────────────────
                  const _FieldLabel(label: 'كلمة المرور'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    enabled: !isLoading,
                    style: const TextStyle(
                      fontSize: 14,
                      color: LoginColors.textPrimary,
                    ),
                    decoration:
                        _inputDeco(
                          hint: '••••••••',
                          icon: Icons.lock_outline_rounded,
                        ).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: LoginColors.textSecondary,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                    validator: (v) => v == null || v.isEmpty
                        ? 'يرجى إدخال كلمة المرور'
                        : null,
                    onFieldSubmitted: (_) => _submit(context),
                  ),

                  const SizedBox(height: 16),

                  // ── تذكرني + نسيت كلمة المرور ─────────────────────
                  Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _remember,
                          onChanged: (v) =>
                              setState(() => _remember = v ?? false),
                          activeColor: LoginColors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'تذكرني',
                        style: TextStyle(
                          fontSize: 13,
                          color: LoginColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {},
                        style: TextButton.styleFrom(
                          foregroundColor: LoginColors.blue,
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'نسيت كلمة المرور؟',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // ── زر تسجيل الدخول الرئيسي ─────────────────────
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : () => _submit(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LoginColors.blue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: LoginColors.blue.withOpacity(
                          .6,
                        ),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.login_rounded, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'تسجيل الدخول',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // ── Footer ────────────────────────────────────────
                  Center(
                    child: Text(
                      'نظام إدارة قفاص الطماطم · الإصدار 1.0.0',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _submit(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().login(_userCtrl.text.trim(), _passCtrl.text);
    }
  }

  InputDecoration _inputDeco({required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: LoginColors.textSecondary.withOpacity(.5),
        fontSize: 13,
      ),
      prefixIcon: Icon(icon, size: 18, color: LoginColors.textSecondary),
      filled: true,
      fillColor: const Color(0xFFF8FAFD),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LoginColors.blue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: LoginColors.textPrimary,
      ),
    );
  }
}
