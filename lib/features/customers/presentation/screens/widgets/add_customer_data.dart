import 'package:flutter/material.dart';

class AddCustomerDataWidget extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final Function({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines,
    bool required,
  })
  buildTextField;

  const AddCustomerDataWidget({
    super.key,
    required this.nameController,
    required this.phoneController,
    required this.addressController,
    required this.buildTextField,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: buildTextField(
                controller: nameController,
                label: "اسم العميل",
                icon: Icons.person,
                required: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: buildTextField(
                controller: phoneController,
                label: "رقم الهاتف",
                icon: Icons.phone,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        buildTextField(
          controller: addressController,
          label: "العنوان",
          icon: Icons.location_on,
        ),
      ],
    );
  }
}
