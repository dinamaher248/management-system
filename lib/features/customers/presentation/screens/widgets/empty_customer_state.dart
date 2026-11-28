import 'package:flutter/material.dart';

class EmptyCustomerState extends StatelessWidget {
  const EmptyCustomerState({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 100, color: Color(0xff90CAF9)),
            SizedBox(height: 20),
            Text(
              'اختر عميلاً لعرض تفاصيله',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xff64748B),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'يمكنك عرض الحساب الكامل والفواتير والأقفاص',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
