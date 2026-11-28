import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'operation_type.dart';

class OpButton extends StatelessWidget {
  final OperationType type;
  final VoidCallback onTap;

  const OpButton({super.key, required this.type, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: type.color.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: type.color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(type.icon, color: type.color, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  type.label,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: const Color(0xFF0D1F35),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
