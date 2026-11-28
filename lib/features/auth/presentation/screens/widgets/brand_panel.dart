import 'package:flutter/material.dart';

// ─── Design Tokens ────────────────────────────────────────────────────────────
class LoginColors {
  static const bg = Color(0xFF0D1F35);
  static const blue = Color(0xFF1565C0);
  static const blueLight = Color(0xFF1976D2);
  static const accent = Color(0xFF2979FF);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF0D1F35);
  static const textSecondary = Color(0xFF6B7A8D);
}

class BrandPanel extends StatefulWidget {
  const BrandPanel({super.key});

  @override
  State<BrandPanel> createState() => _BrandPanelState();
}

class _BrandPanelState extends State<BrandPanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _fadeIn = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slideUp = Tween(
      begin: const Offset(0, .08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── خلفية متدرجة ────────────────────────────────────────────────
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0D1F35), Color(0xFF1A3A5C), Color(0xFF1565C0)],
            ),
          ),
        ),

        // ── أشكال زخرفية ────────────────────────────────────────────────
        const Positioned.fill(child: _DecorShapes()),

        // ── المحتوى ──────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 60),
          child: FadeTransition(
            opacity: _fadeIn,
            child: SlideTransition(
              position: _slideUp,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // لوجو + اسم النظام
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .2),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.inventory_2_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'شركة الرؤية للموارد الغذائية',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            'Distribution ERP - إدارة التوزيع والمخازن',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Spacer(),

                  // ── رسم توضيحي ──────────────────────────────────────
                  const _CrateIllustration(),

                  const SizedBox(height: 48),

                  // ── العنوان ──────────────────────────────────────────
                  const Text(
                    'نظام إدارة\nالتوزيع والمخازن',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'إدارة المشتريات والمخازن والسيارات\nوالمبيعات والخزينة بدقة واحترافية',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .7),
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 48),

                  // ── مميزات سريعة ─────────────────────────────────────
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: const [
                      _FeaturePill(
                        icon: Icons.people_alt_rounded,
                        label: 'إدارة العملاء',
                      ),
                      _FeaturePill(
                        icon: Icons.receipt_long_rounded,
                        label: 'الفواتير',
                      ),
                      _FeaturePill(
                        icon: Icons.inventory_2_rounded,
                        label: 'المخزون',
                      ),
                      _FeaturePill(
                        icon: Icons.payments_rounded,
                        label: 'التحصيلات',
                      ),
                    ],
                  ),

                  const Spacer(),

                  // ── الإصدار ──────────────────────────────────────────
                  Text(
                    'الإصدار 1.0.0  ·  ${DateTime.now().year}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .35),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Decorative SVG-style shapes ─────────────────────────────────────────────
class _DecorShapes extends StatelessWidget {
  const _DecorShapes();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ShapesPainter());
  }
}

class _ShapesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    paint.color = Colors.white.withValues(alpha: .03);
    canvas.drawCircle(Offset(size.width * .85, size.height * .15), 200, paint);

    paint.color = Colors.white.withValues(alpha: .025);
    canvas.drawCircle(Offset(size.width * .1, size.height * .8), 150, paint);

    paint.color = const Color(0xFF2979FF).withValues(alpha: .12);
    final path = Path()
      ..moveTo(0, size.height * .6)
      ..quadraticBezierTo(
        size.width * .5,
        size.height * .5,
        size.width,
        size.height * .7,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─── Crate Illustration ───────────────────────────────────────────────────────
class _CrateIllustration extends StatelessWidget {
  const _CrateIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // الدائرة الكبيرة
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: .06),
            ),
          ),
          // مكعبات الأقفاص
          Positioned(
            left: 60,
            bottom: 30,
            child: _CrateBox(size: 70, opacity: .9),
          ),
          Positioned(
            left: 110,
            bottom: 50,
            child: _CrateBox(size: 55, opacity: .7),
          ),
          Positioned(
            left: 30,
            bottom: 55,
            child: _CrateBox(size: 48, opacity: .5),
          ),
          // نجمة طماطم
          Positioned(
            top: 20,
            right: 50,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.red.shade400.withValues(alpha: .8),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.eco, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _CrateBox extends StatelessWidget {
  final double size;
  final double opacity;
  const _CrateBox({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white.withValues(alpha: .08),
        ),
        child: GridView.count(
          crossAxisCount: 3,
          padding: const EdgeInsets.all(4),
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
          children: List.generate(
            9,
            (_) => Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
