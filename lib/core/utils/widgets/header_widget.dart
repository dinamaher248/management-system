import 'package:flutter/material.dart';

class HeaderWidget extends StatelessWidget {
  const HeaderWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Row(
        children: [
          // 1. جزء المستخدم (أقصى اليمين)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(child: Icon(Icons.person)),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "محمود سعيد",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "مدير النظام",
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down),
            ],
          ),

          // 2. مسافة مرنة بتتمدد وتزق اللي بعدها للآخر خالص
          const Expanded(child: SizedBox()),

          // 3. العنوان واللوجو (أقصى الشمال)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: const [
                  Text(
                    "شركة الرؤية للموارد الغذائية",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "نظام إدارة التوزيع والمخازن (ERP)",
                    style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.local_shipping_rounded,
                size: 36,
                color: Colors.blue,
              ),
            ],
          ),
        ],
      ),
    );
  }
}